#!/bin/bash

# check for root rights
if [ `whoami` != root ]; then
echo This script needs root permissions
exit 5
fi

# set default job to all
JOB=$1
if [ "$JOB" == "" ]; then
JOB="ALL"
fi

# get script directory
SOURCE="${BASH_SOURCE[0]}"
DIR="$( dirname "$SOURCE" )"
while [ -h "$SOURCE" ]
do 
  SOURCE="$(readlink "$SOURCE")"
  [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE"
  DIR="$( cd -P "$( dirname "$SOURCE"  )" && pwd )"
done
DIR="$( cd -P "$( dirname "$SOURCE" )" && pwd )"
cd $DIR

install_packages() {
    local pkgfile="$1"
    echo ""
    echo "install packages from $1 .."

    while IFS= read -r line; do
        apt-get -fy install "$line" > /dev/null

        if [ $? -eq 0 ]; then
            echo "$line installed"
        fi
    done < "$pkgfile"
}

if [ $JOB == "ALL" ]; then
apt-get update
install_packages "packages_base"
install_packages "packages_osg"
install_packages "packages_pvr"
fi

# compile COLLADA
if [ $JOB == "ALL" ] || [ $JOB == "COLLADA" ]; then
cd $DIR
if [ ! -e collada-dom/build ]; then
  su $SUDO_USER -c "mkdir -p collada-dom/build"
  cd collada-dom/build
  cmake -DCMAKE_BUILD_TYPE=Release .. && make -j4 && make DESTDIR=./install install
fi
fi

# compile VRPN
if [ $JOB == "ALL" ] || [ $JOB == "VRPN" ]; then
cd $DIR
if [ ! -e VRPN/.git ]; then
  #su $SUDO_USER -c "git clone git://git.cs.unc.edu/vrpn.git $DIR/VRPN"
  su $SUDO_USER -c "git clone https://github.com/vrpn/vrpn.git $DIR/VRPN"
  su $SUDO_USER -c "cd $DIR/VRPN && git submodule update --init"
fi

cd $DIR
if [ ! -e VRPN/build ]; then
  su $SUDO_USER -c "mkdir -p VRPN/build"
  cd VRPN/build
  cmake -DCMAKE_BUILD_TYPE=Release -DVRPN_USE_HID=TRUE -DHIDAPI_INCLUDE_DIR="/usr/include/hidapi" -DHIDAPI_LIBRARY="/usr/lib/x86_64-linux-gnu/libhidapi-libusb.so" .. && make -j4
fi
fi

# get OpenSG source from git
if [ $JOB == "ALL" ] || [ $JOB == "OSG" ]; then
cd $DIR
if [ ! -e OpenSG/.git ]; then
  #su $SUDO_USER -c "git clone git://git.code.sf.net/p/opensg/code $DIR/OpenSG"
  su $SUDO_USER -c "git clone https://github.com/Victor-Haefner/OpenSGDevMaster.git $DIR/OpenSG"
fi

# compile OpenSG
cd $DIR
if [ ! -e OpenSG/build ]; then
  su $SUDO_USER -c "mkdir OpenSG/build"
  cd OpenSG/build
  cmake -Wno-dev -DOSG_FIELDCONTAINER_SHUTDOWN_SILENT=ON -DOSG_ENABLE_QHULL=OFF -DOSG_SHADER_CACHE_MODE=0 -DOSGBUILD_TESTS=OFF -DCMAKE_DISABLE_FIND_PACKAGE_Qt5=ON -DCMAKE_BUILD_TYPE=Release -DCOLLADA_LIBRARY_RELEASE=../../collada-dom/build/install/usr/local/lib/libcollada14dom.so -DCOLLADA_DAE_INCLUDE_DIR=../../collada-dom/build/install/usr/local/include/collada-dom -DCOLLADA_DOM_INCLUDE_DIR=../../collada-dom/build/install/usr/local/include/collada-dom/1.4 ..
  make -j4
fi
fi

# get STEPcode source from git
if [ $JOB == "ALL" ] || [ $JOB == "STEP" ]; then
cd $DIR
if [ ! -e STEPcode/.git ]; then
  su $SUDO_USER -c "git clone https://github.com/stepcode/stepcode.git $DIR/STEPcode"
fi

# compile STEPcode
cd $DIR
if [ ! -e STEPcode/build ]; then
  su $SUDO_USER -c "mkdir STEPcode/build"
  cd STEPcode/build
  cmake -DSC_BUILD_SCHEMAS=ap214e3  -DCMAKE_BUILD_TYPE=Release .. && make -j4 && make sdai_ap214e3
fi
fi

# get OCE source from git
if [ $JOB == "ALL" ] || [ $JOB == "OCE" ]; then
cd $DIR
if [ ! -e oce/.git ]; then
  su $SUDO_USER -c "git clone --branch oce/patches https://github.com/tpaviot/oce $DIR/oce"
fi

# compile OCE
cd $DIR
if [ ! -e oce/build ]; then
  su $SUDO_USER -c "mkdir oce/build"
  cd oce/build
  cmake .. -DBUILD_MODULE_Draw=OFF -DUSE_TK=OFF -DBUILD_MODULE_Visualization=OFF -DUSE_VTK=OFF && make -j4
fi
fi

# get IFC source from git
if [ $JOB == "ALL" ] || [ $JOB == "IFC" ]; then
cd $DIR
if [ ! -e IFC/.git ]; then
  su $SUDO_USER -c "git clone --branch v0.9.0 https://github.com/IfcOpenShell/IfcOpenShell.git $DIR/IFC"
fi

# compile IFC
cd $DIR
if [ ! -e IFC/build ]; then
  su $SUDO_USER -c "mkdir IFC/build"
  cd IFC/build
  cmake ../cmake -DOCC_LIBRARY_DIR=/usr/lib/OCE/ -DOCC_INCLUDE_DIR=/usr/include/OCE -DBUILD_SHARED_LIBS=ON -DBUILD_IFCGEOM=ON -DBUILD_IFCPYTHON=OFF -DBUILD_IFCAPI=OFF -DBUILD_CONVERT=OFF -DBUILD_EXAMPLES=OFF -DBUILD_GEOMSERVER=OFF -DBUILD_BONSAIVIEWER=OFF -DWITH_OPENCASCADE=ON -DWITH_CGAL=OFF -DWITH_MANIFOLD=OFF -DCOLLADA_SUPPORT=OFF -DGLTF_SUPPORT=OFF -DUSD_SUPPORT=OFF -DBUILD_ONLY_COMMON_SCHEMAS=ON && make -j4
fi
fi

# get OPCUA source from git
if [ $JOB == "ALL" ] || [ $JOB == "OPCUA" ]; then
cd $DIR
if [ ! -e OPCUA/.git ]; then
  su $SUDO_USER -c "git clone https://github.com/Victor-Haefner/freeopcua.git $DIR/OPCUA"
fi

# compile OPCUA
cd $DIR
if [ ! -e OPCUA/build ]; then
  su $SUDO_USER -c "mkdir OPCUA/build"
  cd OPCUA/build
  cmake -DSSL_SUPPORT_MBEDTLS=OFF -DBUILD_CLIENT=OFF -DBUILD_SERVER=OFF -DBUILD_PYTHON=OFF -DBUILD_TESTING=OFF .. && make -j4
fi
fi

# get libredwg source from git
if [ $JOB == "ALL" ] || [ $JOB == "DWG" ]; then
cd $DIR
if [ ! -e libredwg/.git ]; then
  su $SUDO_USER -c "git clone https://github.com/Victor-Haefner/libredwg.git $DIR/libredwg"
fi

# compile libredwg
cd $DIR
if [ ! -e libredwg/build ]; then
  su $SUDO_USER -c "mkdir libredwg/build"
  cd libredwg
  sh ./autogen.sh
  ./configure --prefix=$DIR/libredwg/build/usr
  make
  make install
fi
fi
