#!/bin/bash
# Run inside an Ubuntu container: builds, inspects, installs and runs the DEB.
set -e
cd /work
echo '$ gcc -o helloworld helloworld.c';            gcc -o helloworld helloworld.c
echo '$ ./helloworld';                              ./helloworld
rm -rf myapp
echo '$ mkdir -p myapp/DEBIAN myapp/usr/local/bin myapp/usr/share/doc/myapp'
mkdir -p myapp/DEBIAN myapp/usr/local/bin myapp/usr/share/doc/myapp
cp helloworld myapp/usr/local/bin/
cp README.md user_guide.txt myapp/usr/share/doc/myapp/
cp control myapp/DEBIAN/control
echo '$ dpkg-deb --build myapp helloworld_majd_ayash.deb'
dpkg-deb --build --root-owner-group myapp helloworld_majd_ayash.deb
echo '$ dpkg-deb -I helloworld_majd_ayash.deb';     dpkg-deb -I helloworld_majd_ayash.deb
echo '$ dpkg-deb -c helloworld_majd_ayash.deb';     dpkg-deb -c helloworld_majd_ayash.deb
echo '$ dpkg -i helloworld_majd_ayash.deb';         dpkg -i helloworld_majd_ayash.deb
echo '$ dpkg -l | grep helloworld';                 dpkg -l | grep helloworld
echo '$ which helloworld';                          which helloworld
echo '$ helloworld';                                helloworld
