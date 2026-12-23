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
    -DMUJOCO_SOURCE_DIR=%SRC_DIR:\=/% ^
    %RECIPE_DIR:\=/%/studio_standalone
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1

cd %SRC_DIR%\python\studio
bash -xe make_sdist.sh
if errorlevel 1 exit 1

if exist %SRC_DIR%\tempbuilddir_studio rmdir /s /q %SRC_DIR%\tempbuilddir_studio
mkdir %SRC_DIR%\tempbuilddir_studio
set TEMP=%SRC_DIR%\tempbuilddir_studio
cd dist
set MUJOCO_PATH=%PREFIX%\Library
set "MUJOCO_CMAKE_ARGS=-DMUJOCO_PYTHON_USE_SYSTEM_PYBIND11:BOOL=ON -DCMAKE_PROJECT_mujoco_python_INCLUDE=%SRC_DIR:\=/%/build_studio/StudioCxxPreload.cmake -DCMAKE_FIND_PACKAGE_TARGETS_GLOBAL:BOOL=ON %CMAKE_ARGS% -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES=%RECIPE_DIR%\fetchcontent_to_find_package_provider.cmake"
python -m pip install --no-deps mujoco_studio-%PKG_VERSION%.tar.gz
if errorlevel 1 exit 1

xcopy /E /I /Y "%SRC_DIR%\build_studio\bin\assets" "%SP_DIR%\mujoco\studio\assets"
if errorlevel 1 exit 1
