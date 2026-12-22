set "CC=clang-cl.exe"
set "CXX=clang-cl.exe"

set CMAKE_GENERATOR=Ninja
set CMAKE_GENERATOR_PLATFORM=
set CMAKE_GENERATOR_TOOLSET=

if exist build_studio rmdir /s /q build_studio
mkdir build_studio
cd build_studio

cmake ^
    -G "Ninja" ^
    -DCMAKE_INSTALL_PREFIX=%LIBRARY_PREFIX:\=/% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DBUILD_SHARED_LIBS:BOOL=ON ^
    -DCMAKE_INTERPROCEDURAL_OPTIMIZATION:BOOL=OFF ^
    -DMUJOCO_SOURCE_DIR=%SRC_DIR:\=/% ^
    -DPython3_EXECUTABLE=%PYTHON:\=/% ^
    -DMUJOCO_PYTHON_SITE_DIR=%SP_DIR:\=/% ^
    %RECIPE_DIR:\=/%/studio_standalone
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1
