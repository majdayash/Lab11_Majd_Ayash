# helloworld (Majd Ayash) – Lab 11

A simple C program that prints `Hello, World from Majd_Ayash!`.

## Compile
```bash
gcc -o helloworld helloworld.c
```

## Run
```bash
./helloworld
```

## Build the DEB package
```bash
mkdir -p myapp/DEBIAN myapp/usr/local/bin myapp/usr/share/doc/myapp
cp helloworld myapp/usr/local/bin/
cp README.md user_guide.txt myapp/usr/share/doc/myapp/
cp control myapp/DEBIAN/control
dpkg-deb --build myapp helloworld_majd_ayash.deb
```

## Install and run the package
```bash
sudo dpkg -i helloworld_majd_ayash.deb
helloworld
dpkg -l | grep helloworld
```

## Uninstall
```bash
sudo dpkg -r helloworld-majd-ayash
```
