set "CC=clang-cl.exe"
set "CXX=clang-cl.exe"

if exist build_studio rmdir /s /q build_studio
mkdir build_studio
cd build_studio

cmake ^
    -G "Ninja" ^
    -DCMAKE_INSTALL_PREFIX=%LIBRARY_PREFIX:\=/% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DBUILD_SHARED_LIBS:BOOL=ON ^
    -DMUJOCO_SOURCE_DIR=%SRC_DIR:\=/% ^
    -DPython3_EXECUTABLE=%PYTHON:\=/% ^
    -DMUJOCO_PYTHON_SITE_DIR=%SP_DIR:\=/% ^
    %RECIPE_DIR:\=/%/studio_standalone
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1
