set "CC=clang-cl.exe"
set "CXX=clang-cl.exe"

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
    -DMUJOCO_PYTHON_SITE_DIR=%SP_DIR:\=/% ^
    -DFETCHCONTENT_SOURCE_DIR_NEWTON-USD-SCHEMAS=%SP_DIR:\=/% ^
    %RECIPE_DIR:\=/%/usd_standalone
if errorlevel 1 exit 1

cmake --build . --config Release
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1

for /D %%D in ("%SP_DIR%\newton_usd_schemas-*.dist-info") do (
    copy /Y "%%D\licenses\LICENSE*" "%SRC_DIR%\NEWTON_USD_SCHEMAS_LICENSE.md"
)
if errorlevel 1 exit 1
