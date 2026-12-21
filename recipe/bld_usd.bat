mkdir build_usd
cd build_usd

cmake ^
    -G "Ninja" ^
    -DCMAKE_INSTALL_PREFIX=%LIBRARY_PREFIX% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DBUILD_SHARED_LIBS:BOOL=ON ^
    -DMUJOCO_SOURCE_DIR=%SRC_DIR% ^
    -Dpxr_DIR=%LIBRARY_PREFIX% ^
    -DFETCHCONTENT_SOURCE_DIR_NEWTON-USD-SCHEMAS=%SP_DIR% ^
    %RECIPE_DIR%\usd_standalone
if errorlevel 1 exit 1

cmake --build . --config Release
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1
