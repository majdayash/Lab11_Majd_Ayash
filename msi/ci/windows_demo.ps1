# Runs on a Windows machine (GitHub Actions windows runner):
# builds the MSI with WiX, shows metadata, installs it, verifies, and screenshots each step.
$ErrorActionPreference = 'Stop'
$work  = (Resolve-Path "$PSScriptRoot\..\src").Path
$out   = "$PSScriptRoot\..\out"; New-Item -ItemType Directory -Force "$out\screenshots" | Out-Null
$out   = (Resolve-Path $out).Path
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$wsh = New-Object -ComObject WScript.Shell

function Shot($name) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bmp.Save("$out\screenshots\$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "screenshot: $name ($($b.Width)x$($b.Height))"
}
function Visible($exe, $argList) {   # open a maximized, visible window
    Start-Process $exe -ArgumentList $argList -WorkingDirectory $work -WindowStyle Maximized -PassThru
}
function WaitFor($path, $sec = 180) {
    $t = 0; while (-not (Test-Path $path) -and $t -lt $sec) { Start-Sleep 1; $t++ }
    if (-not (Test-Path $path)) { throw "timed out waiting for $path" }
}

# ---------- 1. Build the exe and the MSI in a visible console ----------
@"
@echo on
title Developer Command Prompt - WiX Toolset build (Majd Ayash)
dotnet --version
wix --version
dotnet build HelloWorld.csproj -c Release -o out -nologo -v q
out\helloworld.exe
copy /y out\helloworld.exe .
wix build Product.wxs -arch x64 -o helloworld_majd_ayash.msi
dir helloworld_majd_ayash.msi
@echo done> "$out\build.done"
"@ | Set-Content "$work\build.bat" -Encoding Ascii
$p = Visible 'cmd.exe' '/k build.bat'
WaitFor "$out\build.done"; Start-Sleep 2
Shot '1_wix_build_msi'
Stop-Process -Id $p.Id -Force

# ---------- 2. WiX source in the editor (the MSI tool project) ----------
$p = Visible 'notepad.exe' "`"$work\Product.wxs`""
Start-Sleep 3; Shot '2_wix_project_Product_wxs'
Stop-Process -Id $p.Id -Force

# ---------- 3. MSI metadata (Property table + summary info + features/components) ----------
@'
$ErrorActionPreference = 'Continue'
$host.UI.RawUI.WindowTitle = 'MSI metadata - helloworld_majd_ayash.msi'
$msi = (Resolve-Path .\helloworld_majd_ayash.msi).Path
$i = New-Object -ComObject WindowsInstaller.Installer
function Q($sql) {
  $db = $i.GetType().InvokeMember('OpenDatabase','InvokeMethod',$null,$i,@($msi,0))
  $v = $db.GetType().InvokeMember('OpenView','InvokeMethod',$null,$db,@($sql))
  $v.GetType().InvokeMember('Execute','InvokeMethod',$null,$v,$null)
  $rows = @()
  while ($r = $v.GetType().InvokeMember('Fetch','InvokeMethod',$null,$v,$null)) {
    $n = $r.GetType().InvokeMember('FieldCount','GetProperty',$null,$r,$null)
    $rows += ,(1..$n | ForEach-Object { $r.GetType().InvokeMember('StringData','GetProperty',$null,$r,$_) })
  }
  $rows
}
Write-Host "PS C:\work> Get-MsiProperties .\helloworld_majd_ayash.msi" -ForegroundColor Yellow
Q "SELECT Property, Value FROM Property" | ForEach-Object { [pscustomobject]@{Property=$_[0]; Value=$_[1]} } |
  Where-Object Property -in 'ProductName','ProductVersion','Manufacturer','ProductCode','UpgradeCode','ProductLanguage','ARPCONTACT','ARPCOMMENTS','ARPHELPLINK','ALLUSERS' |
  Format-Table -AutoSize | Out-Host
Write-Host "PS C:\work> Get-MsiTables Feature, Component, Directory, File" -ForegroundColor Yellow
Q "SELECT Feature, Title FROM Feature" | ForEach-Object { "Feature   : {0}  ({1})" -f $_[0], $_[1] }
Q "SELECT Component, Directory_ FROM Component" | ForEach-Object { "Component : {0,-20} -> {1}" -f $_[0], $_[1] }
Q "SELECT Directory, DefaultDir FROM Directory" | ForEach-Object { "Directory : {0,-20} {1}" -f $_[0], $_[1] }
Q "SELECT FileName, FileSize FROM File" | ForEach-Object { "File      : {0,-40} {1} bytes" -f $_[0], $_[1] }
$s = $i.GetType().InvokeMember('SummaryInformation','GetProperty',$null,$i,@($msi,0))
Write-Host "`nPS C:\work> Get-MsiSummaryInfo .\helloworld_majd_ayash.msi" -ForegroundColor Yellow
@{2='Title';3='Subject';4='Author';6='Comments';7='Template'}.GetEnumerator() | Sort-Object Name | ForEach-Object {
  "{0,-9}: {1}" -f $_.Value, $s.GetType().InvokeMember('Property','GetProperty',$null,$s,@($_.Name)) }
'done' | Set-Content $env:DONEFILE
'@ | Set-Content "$work\metadata.ps1"
$env:DONEFILE = "$out\meta.done"
$p = Visible 'powershell.exe' '-NoExit -ExecutionPolicy Bypass -File metadata.ps1'
WaitFor "$out\meta.done"; Start-Sleep 2
Shot '3_msi_metadata'
Stop-Process -Id $p.Id -Force

# ---------- 4. Install with msiexec /qb ----------
@"
@echo on
title Installing helloworld_majd_ayash.msi
msiexec /i helloworld_majd_ayash.msi /qb+ /l*v "$out\install.log"
@echo off
echo.
echo msiexec exit code: %errorlevel%
"@ | Set-Content "$work\install.bat" -Encoding Ascii
$p = Visible 'cmd.exe' '/k install.bat'
# /qb+ shows a modal "completed" dialog at the end; wait for it, capture, then dismiss it
$t = 0; while ($t -lt 60) {
    Start-Sleep 1; $t++
    if (Test-Path "$out\install.log") {
        $log = Get-Content "$out\install.log" -Raw -ErrorAction SilentlyContinue
        if ($log -match 'Installation success or error status: (\d+)') { break }
    }
}
Start-Sleep 3
Shot '4_msiexec_install_qb'
$wsh.AppActivate('Windows Installer') | Out-Null; Start-Sleep 1; $wsh.SendKeys('{ENTER}'); Start-Sleep 3
Shot '4b_msiexec_install_finished'
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Get-Process msiexec -ErrorAction SilentlyContinue | Where-Object MainWindowTitle | Stop-Process -Force -ErrorAction SilentlyContinue

# ---------- 5. Verify install + run the app from a new console ----------
@'
$host.UI.RawUI.WindowTitle = 'Verify installation - HelloWorld Majd Ayash'
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine')   # pick up PATH added by the MSI
function p($c) { Write-Host "PS C:\> $c" -ForegroundColor Yellow; Invoke-Expression $c | Out-Host }
Set-Location C:\
p "Get-Package -Name 'HelloWorld*' | Format-Table Name, Version, ProviderName, Source -AutoSize"
p "Get-ChildItem 'C:\Program Files\HelloWorld_Majd_Ayash' | Format-Table Name, Length, LastWriteTime -AutoSize"
p "Get-Command helloworld | Select-Object -ExpandProperty Source"
p "helloworld"
'done' | Set-Content $env:DONEFILE
'@ | Set-Content "$work\verify.ps1"
$env:DONEFILE = "$out\verify.done"
$p = Visible 'powershell.exe' '-NoExit -ExecutionPolicy Bypass -File verify.ps1'
WaitFor "$out\verify.done"; Start-Sleep 2
Shot '5_installed_and_run_helloworld'
Stop-Process -Id $p.Id -Force

# ---------- 6. Control Panel > Programs and Features ----------
Start-Process control.exe 'appwiz.cpl'
Start-Sleep 8
$wsh.AppActivate('Programs and Features') | Out-Null; Start-Sleep 1
$wsh.SendKeys('{TAB}'); Start-Sleep 1; $wsh.SendKeys('HelloWorld'); Start-Sleep 2
Shot '6_control_panel_programs_and_features'
(New-Object -ComObject Shell.Application).Windows() | ForEach-Object { try { $_.Quit() } catch {} }

# ---------- 7. Launch from the Start Menu shortcut ----------
$lnk = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\HelloWorld Majd Ayash\HelloWorld Majd Ayash.lnk"
$p = Start-Process $lnk -WindowStyle Maximized -PassThru
Start-Sleep 4
Shot '7_run_from_start_menu_shortcut'
Get-Process cmd -ErrorAction SilentlyContinue | Where-Object MainWindowTitle -match 'cmd|helloworld' | Stop-Process -Force -ErrorAction SilentlyContinue

Copy-Item "$work\helloworld_majd_ayash.msi" $out
Remove-Item "$out\*.done"
Write-Host "All steps finished."
