# Runs on a Windows machine (GitHub Actions windows runner):
# builds the MSI with WiX, shows metadata, installs it, verifies, and screenshots each step.
$ErrorActionPreference = 'Stop'
$work  = (Resolve-Path "$PSScriptRoot\..\src").Path
$out   = "$PSScriptRoot\..\out"; New-Item -ItemType Directory -Force "$out\screenshots" | Out-Null
$out   = (Resolve-Path $out).Path
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$wsh = New-Object -ComObject WScript.Shell
(New-Object -ComObject Shell.Application).MinimizeAll()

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

# ---------- 3. MSI metadata (3a: Property table + summary info, 3b: features/components/dirs/files) ----------
@'
param([string]$Part)
$ErrorActionPreference = 'Continue'
$host.UI.RawUI.WindowTitle = 'MSI metadata - helloworld_majd_ayash.msi'
$msi = (Resolve-Path .\helloworld_majd_ayash.msi).Path
$i = New-Object -ComObject WindowsInstaller.Installer
function Q($sql) {
  $db = $i.GetType().InvokeMember('OpenDatabase','InvokeMethod',$null,$i,@($msi,0))
  $v  = $db.GetType().InvokeMember('OpenView','InvokeMethod',$null,$db,@($sql))
  [void]$v.GetType().InvokeMember('Execute','InvokeMethod',$null,$v,$null)
  $rows = @()
  while ($r = $v.GetType().InvokeMember('Fetch','InvokeMethod',$null,$v,$null)) {
    $n = [int]$r.GetType().InvokeMember('FieldCount','GetProperty',$null,$r,$null)
    $rows += ,@(foreach ($k in 1..$n) { ($r.GetType().InvokeMember('StringData','GetProperty',$null,$r,[object[]]@([int]$k))) -replace '^[^|]*\|', '' })
  }
  return ,$rows
}
function Show-Cmd($t) { Write-Host "PS C:\work> $t" -ForegroundColor Yellow }
if ($Part -eq 'a') {
  Show-Cmd "# Property table of helloworld_majd_ayash.msi (queried with the WindowsInstaller.Installer COM API)"
  (Q "SELECT Property, Value FROM Property") | ForEach-Object { [pscustomobject]@{Property=$_[0]; Value=$_[1]} } |
    Where-Object Property -in 'ProductName','ProductVersion','Manufacturer','ProductCode','UpgradeCode','ProductLanguage','ARPCONTACT','ARPCOMMENTS','ARPHELPLINK','ALLUSERS' |
    Format-Table -AutoSize | Out-Host
  $s = $i.GetType().InvokeMember('SummaryInformation','GetProperty',$null,$i,@($msi,0))
  Show-Cmd "# Summary Information stream of helloworld_majd_ayash.msi"
  foreach ($k in 2,3,4,7) { "{0,-9}: {1}" -f @{2='Title';3='Subject';4='Author';7='Template'}[$k], ($s.GetType().InvokeMember('Property','GetProperty',$null,$s,@($k))) }
} else {
  Show-Cmd "# Feature / Component / Directory / File / Shortcut tables of helloworld_majd_ayash.msi"
  (Q "SELECT Feature, Title FROM Feature")        | ForEach-Object { "Feature   : {0,-20} {1}" -f $_[0], $_[1] }
  ""
  (Q "SELECT Component, Directory_ FROM Component") | ForEach-Object { "Component : {0,-20} -> {1}" -f $_[0], $_[1] }
  ""
  (Q "SELECT Directory, DefaultDir FROM Directory") | ForEach-Object { "Directory : {0,-20} {1}" -f $_[0], $_[1] }
  ""
  (Q "SELECT FileName, FileSize FROM File")       | ForEach-Object { "File      : {0,-20} {1} bytes" -f $_[0], $_[1] }
  ""
  (Q "SELECT Name, Target FROM Shortcut")         | ForEach-Object { "Shortcut  : {0,-20} -> {1}" -f $_[0], $_[1] }
}
'done' | Set-Content $env:DONEFILE
'@ | Set-Content "$work\metadata.ps1"
foreach ($part in 'a', 'b') {
    $env:DONEFILE = "$out\meta$part.done"
    $p = Visible 'powershell.exe' "-NoLogo -NoExit -ExecutionPolicy Bypass -File metadata.ps1 -Part $part"
    WaitFor $env:DONEFILE; Start-Sleep 2
    Shot "3${part}_msi_metadata"
    Stop-Process -Id $p.Id -Force
}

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
$t = 0; while ($t -lt 25) {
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
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2
Start-Process control.exe 'appwiz.cpl'
Start-Sleep 8
$wsh.AppActivate('Programs and Features') | Out-Null; Start-Sleep 1
$wsh.SendKeys('% '); Start-Sleep 1; $wsh.SendKeys('x'); Start-Sleep 2        # maximize
Shot '6a_control_panel_programs_and_features'
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Mouse {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, IntPtr e);
  public static void Click(int x, int y) { SetCursorPos(x, y); mouse_event(2,0,0,0,IntPtr.Zero); mouse_event(4,0,0,0,IntPtr.Zero); }
}
"@
[Mouse]::Click(900, 43); Start-Sleep 1                       # search box (window is maximized at 1024x768)
$wsh.SendKeys('HelloWorld'); Start-Sleep 5                   # filter the program list
[Mouse]::Click(300, 217); Start-Sleep 3                      # select the first (only) row
Shot '6b_control_panel_helloworld_selected'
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
