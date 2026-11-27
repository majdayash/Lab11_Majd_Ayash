# Lab 11 – Configuration and Deployment Tools (Majd Ayash)

Software Tools Lab – Fall 2026-2027

## Part 3 – DEB package (`deb/`)
| File | Description |
|------|-------------|
| `deb/helloworld_majd_ayash.deb` | Debian package (installs `/usr/local/bin/helloworld`) |
| `deb/source.zip` | Source code (`helloworld.c`, README, user guide, control file) |
| `deb/src/` | Source code, control file, and `build_deb.sh` build script |
| `deb/src/control` | Debian control file (package metadata) |
| `deb/screenshots/` | Proof of build, metadata, install, and execution |

Build was done in an Ubuntu 24.04 (amd64) Docker container:
```bash
cd deb/src
docker run --rm --platform linux/amd64 -v "$PWD":/work ubuntu:24.04 \
  bash -c "apt-get update && apt-get install -y gcc dpkg-dev && /work/build_deb.sh"
```

### Screenshots
1. `1_build_deb.png` – compile, directory structure, control file, `dpkg-deb --build`
2. `2_deb_metadata_and_contents.png` – `dpkg-deb -I` / `dpkg-deb -c`
3. `3_install_and_run.png` – `dpkg -i`, `dpkg -l | grep helloworld`, `apt list --installed`, running `helloworld`

## Part 2 – MSI package
_Coming next._
