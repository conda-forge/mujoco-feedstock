set "CC=clang-cl.exe"
set "CXX=clang-cl.exe"

set CMAKE_GENERATOR=Ninja
set CMAKE_GENERATOR_PLATFORM=
set CMAKE_GENERATOR_TOOLSET=

mkdir build_usd
cd build_usd

cmake ^
    -G "Ninja" ^
    -DCMAKE_INSTALL_PREFIX=%LIBRARY_PREFIX:\=/% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DBUILD_SHARED_LIBS:BOOL=ON ^
    -DCMAKE_INTERPROCEDURAL_OPTIMIZATION:BOOL=OFF ^
    -DMUJOCO_SOURCE_DIR=%SRC_DIR:\=/% ^
    -Dpxr_DIR=%LIBRARY_PREFIX:\=/% ^
    -DPython3_EXECUTABLE=%PYTHON:\=/% ^
    -DFETCHCONTENT_SOURCE_DIR_NEWTON-USD-SCHEMAS=%SP_DIR:\=/% ^
    %RECIPE_DIR:\=/%/usd_standalone
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1

for /D %%D in ("%SP_DIR%\newton_usd_schemas-*.dist-info") do (
    copy /Y "%%D\licenses\LICENSE*" "%SRC_DIR%\NEWTON_USD_SCHEMAS_LICENSE.md"
)
if errorlevel 1 exit 1

cd %SRC_DIR%\python\usd
bash -xe make_sdist.sh
if errorlevel 1 exit 1

rmdir /s /q %SRC_DIR%\tempbuilddir_usd
mkdir %SRC_DIR%\tempbuilddir_usd
set TEMP=%SRC_DIR%\tempbuilddir_usd
cd dist
set MUJOCO_PATH=%PREFIX%\Library
set MUJOCO_PLUGIN_PATH=%MUJOCO_PATH%\bin\mujoco_plugin
set "MUJOCO_CMAKE_ARGS=-DMUJOCO_PYTHON_USE_SYSTEM_PYBIND11:BOOL=ON -Dpxr_DIR=%LIBRARY_PREFIX:\=/% -DCMAKE_FIND_PACKAGE_TARGETS_GLOBAL:BOOL=ON %CMAKE_ARGS% -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES=%RECIPE_DIR%\fetchcontent_to_find_package_provider.cmake"
python -m pip install --no-deps mujoco_usd-%PKG_VERSION%.tar.gz
if errorlevel 1 exit 1
