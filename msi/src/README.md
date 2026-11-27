# HelloWorld (Majd Ayash) – MSI package

A C# console app that prints `Hello, World from Majd_Ayash!`, packaged as an MSI with the WiX Toolset.

## Requirements (Windows)
- .NET SDK 8 or later (`dotnet`)
- WiX Toolset v5: `dotnet tool install --global wix --version 5.0.2`

## Compile and run
```bat
dotnet build HelloWorld.csproj -c Release -o out
out\helloworld.exe
```

## Build the MSI
```bat
copy out\helloworld.exe .
wix build Product.wxs -arch x64 -o helloworld_majd_ayash.msi
```

## Install, run, uninstall
```bat
msiexec /i helloworld_majd_ayash.msi /qb
"C:\Program Files\HelloWorld_Majd_Ayash\helloworld.exe"
msiexec /x helloworld_majd_ayash.msi /qb
```
