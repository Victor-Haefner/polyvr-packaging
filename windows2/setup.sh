#!/bin/bash

# !before you launch this script!
#  install Visual Studio 2019
#  install python 3.8

source utils.sh

DIR=$(getExecutionDir)
GENERATOR=$(getGenerator)
echo "Running windows polyvr build setup in $DIR"
echo " Build generator: $GENERATOR"


# change the disk as required
rootDir="/c"
if [ ! -e $rootDir ]; then
	rootDir="/c"
fi


libDir="$rootDir/usr/lib"
incDir="$rootDir/usr/include"
vcpkgDir="$rootDir/usr/vcpkg"
vcpkgIncDir="$vcpkgDir/installed/x64-windows/include"
vcpkgLibDir="$vcpkgDir/installed/x64-windows/lib"

mkDir $libDir
mkDir $incDir

downloadRepository $vcpkgDir https://github.com/Microsoft/vcpkg.git
downloadRepository repositories/cef https://github.com/chromiumembedded/cef-project.git
downloadRepository repositories/opensg https://github.com/Victor-Haefner/OpenSGDevMaster.git
downloadRepository repositories/openvr https://github.com/ValveSoftware/openvr.git
downloadRepository repositories/collada https://github.com/Victor-Haefner/collada-dom.git
downloadRepository repositories/polyvr https://github.com/Victor-Haefner/polyvr.git
downloadRepository repositories/oce https://github.com/Victor-Haefner/oce.git
downloadRepository repositories/ifc https://github.com/Victor-Haefner/IfcOpenShell.git
downloadRepository repositories/opcua https://github.com/Victor-Haefner/freeopcua.git
downloadRepository repositories/dwg https://github.com/Victor-Haefner/libredwg.git


# ------------------------------------- install basic dependencies ----------------------------------------
cd $vcpkgDir

if [ ! -e vcpkg.exe ]; then
	./bootstrap-vcpkg.sh
fi

#if [ -e donotrun.txt ]; then
./vcpkg.exe integrate install
#./vcpkg.exe install mimalloc:x64-windows	# being tested
./vcpkg.exe install zlib:x64-windows          # find_package(ZLIB REQUIRED)                 target_link_libraries(main PRIVATE ZLIB::ZLIB)
./vcpkg.exe install libpng:x64-windows        # find_package(libpng CONFIG REQUIRED)        target_link_libraries(main PRIVATE png)
./vcpkg.exe install libjpeg-turbo:x64-windows # find_package(JPEG REQUIRED)                 target_link_libraries(main PRIVATE ${JPEG_LIBRARIES})         target_include_directories(main PRIVATE ${JPEG_INCLUDE_DIR})
./vcpkg.exe install libxml2:x64-windows       # find_package(LibXml2 REQUIRED)              target_link_libraries(main PRIVATE ${LIBXML2_LIBRARIES})      target_include_directories(main PRIVATE ${LIBXML2_INCLUDE_DIR})
./vcpkg.exe install freetype:x64-windows      # find_package(freetype CONFIG REQUIRED)      target_link_libraries(main PRIVATE freetype)
./vcpkg.exe install tiff:x64-windows 
./vcpkg.exe install gdal:x64-windows 
./vcpkg.exe install cgal:x64-windows 
./vcpkg.exe install curl:x64-windows 
./vcpkg.exe install fftw3:x64-windows 
./vcpkg.exe install libqrencode:x64-windows 
./vcpkg.exe install icu:x64-windows 
./vcpkg.exe install jsoncpp:x64-windows 
./vcpkg.exe install lapack:x64-windows       # TODO: does not compile yet, needs fortran??
./vcpkg.exe install libssh2:x64-windows 
./vcpkg.exe install freeglut:x64-windows
./vcpkg.exe install cryptopp:x64-windows 
./vcpkg.exe install python3:x64-windows
./vcpkg.exe install boost:x64-windows
./vcpkg.exe install glew:x64-windows
./vcpkg.exe install eigen3:x64-windows
./vcpkg.exe install ffmpeg:x64-windows
./vcpkg.exe install openal-soft:x64-windows
#./vcpkg.exe install collada-dom:x64-windows   # segfaults in DAE::open, building from source down below
./vcpkg.exe install bullet3:x64-windows
cp $vcpkgDir/installed/x64-windows/lib/libxml2.lib $vcpkgDir/installed/x64-windows/lib/xml2.lib #  gettext failes without the file xml2.lib
#./vcpkg.exe install imgui[core,opengl3-binding,glut-binding]:x64-windows #--recurse
cp $vcpkgDir/installed/x64-windows/lib/qhull_r.lib $vcpkgDir/installed/x64-windows/lib/qhullstatic_r.lib #  opensg expects qhullstatic_r.lib
#fi

# when using vcpkg collada
#cp buildtrees/collada-dom/x64-windows-rel/dom/src/1.4/colladadom141.lib $vcpkgLibDir/
#cp buildtrees/collada-dom/x64-windows-rel/dom/src/1.5/colladadom150.lib $vcpkgLibDir/

cmakeExe=$vcpkgDir/$(find ./downloads/tools -name cmake.exe | tail -n 1)
echo " using cmake: $cmakeExe"
echo " using generator: $GENERATOR"
echo " directories:"
echo "  vcpkgDir: $vcpkgDir"
echo "  incDir: $incDir"
echo "  libDir: $libDir"

# ------------------------------------- compile COLLADA ----------------------------------------
#rm -rf $DIR/repositories/collada/build

cd $DIR/repositories
if [ ! -e collada/build ]; then
	echo "compile collada"
	mkdir collada/build
	cd collada/build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DCMAKE_BUILD_TYPE=Release -DOPT_COLLADA15=OFF ..
	$cmakeExe --build . --config Release

	d_inc=$incDir/Collada/
	mkdir -p $d_inc
	mkdir -p $libDir/collada

	cd $DIR/repositories/collada
	cp -r dom/include/* $d_inc/
	cp -r build/dom/Release/* $libDir/collada/
	cp build/dom/src/1.4/Release/* $libDir/collada/

fi

# ------------------------------------- compile OpenSG ----------------------------------------
#rm -rf $DIR/repositories/opensg/build

echo "$cmakeExe -G \"$GENERATOR\" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DOSGBUILD_TESTS=OFF -DCMAKE_BUILD_TYPE=Release -DCOLLADA_DAE_INCLUDE_DIR=$incDir/Collada -DCOLLADA_DOM_INCLUDE_DIR=$incDir/Collada/1.4 -DCOLLADA_LIBRARY_RELEASE=$libDir/collada/collada-dom2.5-dp-vc100-mt.lib -DOSG_WITH_COLLADA_NAMESPACE=ON .."

# TODO: replace vcpkg freeglut.lib and freeglut.dll by the one compiled from the source in polyvr, maybe put it in a separate lib?

cd $DIR/repositories
if [ ! -e opensg/build ]; then
	echo "compile opensg"
	mkdir opensg/build
	cd opensg/build
	
	# with vcpkg collada
	#$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DOSGBUILD_TESTS=OFF -DCMAKE_BUILD_TYPE=Release -DCOLLADA_DAE_INCLUDE_DIR=$vcpkgDir/installed/x64-windows/include/collada-dom2.5 -DCOLLADA_DOM_INCLUDE_DIR=$vcpkgDir/installed/x64-windows/include/collada-dom2.5/1.4 -DOSG_WITH_COLLADA_NAMESPACE=ON ..
	
	# with collada from repo
	$cmakeExe -G "$GENERATOR" -DOSG_ENABLE_C++20=ON -DOSG_ENABLE_VTK=OFF -DOSG_FIELDCONTAINER_SHUTDOWN_SILENT=TRUE -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DOSGBUILD_TESTS=OFF -DCMAKE_BUILD_TYPE=Release -DCOLLADA_DAE_INCLUDE_DIR=$incDir/Collada -DCOLLADA_DOM_INCLUDE_DIR=$incDir/Collada/1.4 -DCOLLADA_LIBRARY_RELEASE=$libDir/collada/collada-dom2.5-dp-vc100-mt.lib -DOSG_WITH_COLLADA_NAMESPACE=ON ..
	$cmakeExe --build . --config Release

	d_inc=$incDir/OpenSG/
	mkdir -p $d_inc
	mkdir -p $libDir/opensg

	cd $DIR/repositories/opensg
	find Source -name "*.h" -exec cp {} $d_inc \;
	find Source -name "*.inl" -exec cp {} $d_inc \;
	find build/Source -name "*.h" -exec cp {} $d_inc \;
	cp Source/WindowSystem/WIN32/OSGNativeWindow.h $d_inc
	cp -r build/bin/Release/* $libDir/opensg/
fi

# ------------------------------------- compile OpenVR ----------------------------------------
cd $DIR/repositories
if [ ! -e openvr/build ]; then
	echo "compile openvr"
	mkdir openvr/build
	cd openvr/build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED=ON ..
	$cmakeExe --build . --config Release

	d_inc=$incDir/OpenVR/
	mkdir -p $d_inc
	mkdir -p $libDir/openvr

	cd $DIR/repositories/openvr
	cp headers/* $d_inc/
	cp bin/win64/Release/* $libDir/openvr/
fi

# ------------------------------------- compile CEF ----------------------------------------
#rm -rf $DIR/repositories/cef/build

echo "$cmakeExe -G \"$GENERATOR\" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DCEF_RUNTIME_LIBRARY_FLAG=/MD -DUSE_SANDBOX=Off .."
	
cd $DIR/repositories
if [ ! -e cef/build ]; then
	echo "compile cef"
	mkdir cef/build
	cd cef/build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DCEF_RUNTIME_LIBRARY_FLAG=";/MD" -DUSE_SANDBOX=Off ..
	$cmakeExe --build . --config Release

	d_inc=$incDir/CEF/
	mkdir -p $d_inc
	mkdir -p $libDir/cef
	
	cd $DIR/repositories/cef
	cp -r third_party/cef/*/include $d_inc/;
	cp -r build/Release/* $libDir/cef/
	cp -r build/libcef_dll_wrapper/Release/* $libDir/cef/
	cp third_party/cef/*/Release/libcef.lib $libDir/cef/
fi

#rm -rf $DIR/repositories/polyvr/ressources/cefWin/build
cd $DIR/repositories/polyvr/ressources/cefWin
if [ ! -e build ]; then
	echo "compile cef subprocess executable"
	mkdir build
	cd build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake ..
	$cmakeExe --build . --config Release
	cp Release/CefSubProcessWin.exe ../
	cp $libDir/cef/*.pak $DIR/repositories/polyvr/ressources/cefWin/
	cp $libDir/cef/locales $DIR/repositories/polyvr/ressources/cefWin/
fi

# ------------------------------------- compile OCE ----------------------------------------

cd $DIR/repositories
if [ ! -e oce/build ]; then
	echo "compile oce"
	
	# we have to move the oce folder because of paths lengths issues during compilation.. fck windows..
	tmpOCE=$rootDir/tmp
	mkdir -p $tmpOCE
	mv $DIR/repositories/oce $tmpOCE/
	
	mkdir $tmpOCE/oce/build
	cd $tmpOCE/oce/build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DVCPKG_MANIFEST_MODE=OFF -DCMAKE_BUILD_TYPE=Release -DBUILD_MODULE_Draw=OFF -DUSE_TK=OFF -DBUILD_MODULE_Visualization=OFF -DUSE_VTK=OFF  ..
	$cmakeExe --build . --config Release
	
	cd $DIR/repositories
	mv $tmpOCE/oce $DIR/repositories/
	

	d_inc=$incDir/OCE/
	mkdir -p $d_inc
	mkdir -p $libDir/oce

	cd $DIR/repositories/oce
	cp -R build/inc/* $d_inc/
	find src -type f \( \
		-name '*.h' -o \
		-name '*.hxx' -o \
		-name '*.lxx' -o \
		-name '*.pxx' \
		\) -exec cp -t $d_inc/ {} +
	
	
	cp -r build/win64/vc14/bin/* "$libDir/oce/"
	cp -r build/win64/vc14/lib/* "$libDir/oce/"
fi

# ------------------------------------- compile IFC ----------------------------------------

cd $DIR/repositories
if [ ! -e ifc/build ]; then
	echo "compile ifc"
	mkdir ifc/build
	cd ifc/build
	
	# add those lines for debug symbols
	#	-DCMAKE_CXX_FLAGS_RELEASE="/O2 /Ob2 /DNDEBUG /Zi" \
	#	-DCMAKE_SHARED_LINKER_FLAGS_RELEASE="/DEBUG:FULL /OPT:REF /OPT:ICF /INCREMENTAL:NO" \
	
	MSYS2_ARG_CONV_EXCL='-DCMAKE_CXX_FLAGS_RELEASE=;-DCMAKE_SHARED_LINKER_FLAGS_RELEASE=' \
	$cmakeExe -G "$GENERATOR" \
		-DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake \
		-DVCPKG_TARGET_TRIPLET=x64-windows \
		-DCMAKE_BUILD_TYPE=Release \
		-DOCC_INCLUDE_DIR=$incDir/OCE \
		-DOCC_LIBRARY_DIR=$libDir/oce \
		-DUNICODE_SUPPORT=ON \
		-DCOLLADA_SUPPORT=OFF \
		-DBUILD_IFCPYTHON=OFF \
		-DBUILD_EXAMPLES=OFF \
		-DBUILD_IFCAPI=OFF \
		-DBUILD_CONVERT=OFF \
		-DBUILD_GEOMSERVER=OFF \
		-DBUILD_BONSAIVIEWER=OFF \
		-DWITH_MANIFOLD=OFF \
		-DGLTF_SUPPORT=OFF \
		-DWITH_CGAL=OFF \
		-DUSD_SUPPORT=OFF \
		-DBUILD_SHARED_LIBS=ON \
		-DBUILD_IFCGEOM=ON \
		-DWITH_OPENCASCADE=ON \
		-DCMAKE_SHARED_LINKER_FLAGS="bcrypt.lib" \
		-DBUILD_ONLY_COMMON_SCHEMAS=ON \
		../cmake
	$cmakeExe --build . --config Release

	d_inc=$incDir/IFC/
	mkdir -p $d_inc/ifcparse/schemas
	mkdir -p $d_inc/ifcgeom
	mkdir -p $d_inc/ifcconvert
	mkdir -p $d_inc/plugin
	mkdir -p $libDir/ifc
	
	cp ifcgeom/Release/* $libDir/ifc/
	cp ifcparse/Release/* $libDir/ifc/
	cp plugin/Release/* $libDir/ifc/
	
	cp -p ../src/ifcparse/*.h $d_inc/ifcparse/
	cp -p ../src/ifcgeom/*.h $d_inc/ifcgeom/
	cp -p ../src/ifcconvert/*.h $d_inc/ifcconvert/
	cp -p ../src/plugin/*.h $d_inc/plugin/
fi

# ------------------------------------- compile DWG ----------------------------------------

#cd $DIR/repositories
#if [ ! -e dwg/build ]; then
#	echo "compile dwg"
#	mkdir dwg/build
#	cd dwg/build
	
	
#	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows -DCMAKE_BUILD_TYPE=Release ../cmake
#	$cmakeExe --build . --config Release

#	d_inc=$incDir/DWG/
#	mkdir -p $d_inc
#	mkdir -p $libDir/dwg
#fi

# ------------------------------------- compile PolyVR ----------------------------------------
#rm -rf $DIR/repositories/polyvr/build

cd $DIR/repositories
if [ ! -e polyvr/build ]; then
	echo "compile polyvr"
	mkdir polyvr/build
	cd polyvr/build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake ..
	$cmakeExe --build . --config Release
	#$cmakeExe --build . --config RelWithDebInfo
fi

cd $DIR/repositories/polyvr/src/cluster
if [ ! -e build ]; then
	echo "compile opensg slave executable"
	mkdir build
	cd build
	
	$cmakeExe -G "$GENERATOR" -DCMAKE_TOOLCHAIN_FILE=$vcpkgDir/scripts/buildsystems/vcpkg.cmake ..
	$cmakeExe --build . --config Release
	cp Release/VRServer.exe ../
fi








