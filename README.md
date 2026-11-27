# Lab 11 – Configuration and Deployment Tools (Majd Ayash)

Software Tools Lab – Fall 2026-2027. Both graded parts (MSI and DEB) are complete.

## Submission files
| Required | File |
|---|---|
| MSI package | [`msi/helloworld_majd_ayash.msi`](msi/helloworld_majd_ayash.msi) |
| Debian package | [`deb/helloworld_majd_ayash.deb`](deb/helloworld_majd_ayash.deb) |
| Source code | [`source.zip`](source.zip) (C# + WiX for MSI, C + control file for DEB, READMEs) |
| Debian control file | [`deb/src/control`](deb/src/control) |
| MSI metadata | [`msi/screenshots/3a_msi_metadata.png`](msi/screenshots/3a_msi_metadata.png), [`3b`](msi/screenshots/3b_msi_metadata.png) |

## Part 2 – MSI package (Windows, WiX Toolset v5)
Source: [`msi/src/`](msi/src/) — `Program.cs` (C#, prints `Hello, World from Majd_Ayash!`), `Product.wxs` (WiX installer), `README.md`, `HelpGuide.txt`.

The installer puts `helloworld.exe`, `README.md` and `HelpGuide.txt` in `C:\Program Files\HelloWorld_Majd_Ayash\`, adds that folder to `PATH`, and creates Start Menu shortcuts.

**MSI structure:** the *Package* holds product metadata (name, version, manufacturer, upgrade code); a *Feature* (`MainFeature`) is the user-visible installable unit; it references *Components* (`AppExe`, `ReadmeFile`, `HelpFile`, `StartMenuShortcuts`) — the smallest units Windows Installer installs/removes; each component is placed in a *Directory* (`INSTALLFOLDER` → Program Files, `AppMenuFolder` → Start Menu).

Built and tested on Windows Server 2022 via GitHub Actions ([workflow](.github/workflows/msi.yml), [script](msi/ci/windows_demo.ps1)).

| Screenshot | Shows |
|---|---|
| [1_wix_build_msi](msi/screenshots/1_wix_build_msi.png) | compiling the C# app and `wix build` creating the MSI |
| [2_wix_project_Product_wxs](msi/screenshots/2_wix_project_Product_wxs.png) | the WiX project (package, feature, components, directories) |
| [3a_msi_metadata](msi/screenshots/3a_msi_metadata.png) | MSI Property table + summary info |
| [3b_msi_metadata](msi/screenshots/3b_msi_metadata.png) | Feature / Component / Directory / File / Shortcut tables |
| [4_msiexec_install_qb](msi/screenshots/4_msiexec_install_qb.png) | `msiexec /i helloworld_majd_ayash.msi /qb+` – setup completed successfully |
| [4b_msiexec_install_finished](msi/screenshots/4b_msiexec_install_finished.png) | msiexec exit code 0 |
| [5_installed_and_run_helloworld](msi/screenshots/5_installed_and_run_helloworld.png) | installed package, files, and running `helloworld` |
| [6a](msi/screenshots/6a_control_panel_programs_and_features.png) / [6b](msi/screenshots/6b_control_panel_helloworld_selected.png) | Control Panel → Programs and Features |
| [7_run_from_start_menu_shortcut](msi/screenshots/7_run_from_start_menu_shortcut.png) | running the app from its Start Menu shortcut |

## Part 3 – DEB package (Debian/Ubuntu)
Source: [`deb/src/`](deb/src/) — `helloworld.c`, `control`, `README.md`, `user_guide.txt`, `build_deb.sh`.

**DEB structure:** `myapp/DEBIAN/control` holds the package metadata (Package, Version, Section, Priority, Architecture, Maintainer, Description) that `dpkg`/`apt` use to install, upgrade and remove the package; `myapp/usr/local/bin/` holds the binary and `myapp/usr/share/doc/myapp/` the README and user guide. `dpkg-deb --build` archives this tree into the `.deb`.

Built and tested in an Ubuntu 24.04 (amd64) Docker container:
```bash
cd deb/src
docker run --rm --platform linux/amd64 -v "$PWD":/work ubuntu:24.04 \
  bash -c "apt-get update && apt-get install -y gcc dpkg-dev && /work/build_deb.sh"
```

| Screenshot | Shows |
|---|---|
| [1_build_deb](deb/screenshots/1_build_deb.png) | compile, directory structure, control file, `dpkg-deb --build` |
| [2_deb_metadata_and_contents](deb/screenshots/2_deb_metadata_and_contents.png) | `dpkg-deb -I` / `dpkg-deb -c` |
| [3_install_and_run](deb/screenshots/3_install_and_run.png) | `dpkg -i`, `dpkg -l \| grep helloworld`, `apt list --installed`, running `helloworld` |
