setlocal EnableDelayedExpansion

if exist build_studio rmdir /s /q build_studio
mkdir build_studio
cd build_studio

for /f "delims=" %%i in ('"%PYTHON%" -c "import sysconfig; print(sysconfig.get_path('purelib'))"') do set SITE_PACKAGES=%%i

set "SRC_DIR_CMAKE=%SRC_DIR:\=/%"
set "SITE_PACKAGES_CMAKE=%SITE_PACKAGES:\=/%"

cmake %CMAKE_ARGS% -GNinja ^
      -DCMAKE_BUILD_TYPE=Release ^
      -DBUILD_SHARED_LIBS:BOOL=ON ^
      -DCMAKE_INTERPROCEDURAL_OPTIMIZATION:BOOL=OFF ^
      -DMUJOCO_SOURCE_DIR="%SRC_DIR_CMAKE%" ^
      -DMUJOCO_STUDIO_FONTS_DIR="%SRC_DIR_CMAKE%/studio_fonts" ^
      -DPython3_EXECUTABLE="%PYTHON%" ^
      -DMUJOCO_PYTHON_SITE_DIR="%SITE_PACKAGES_CMAKE%" ^
      "%RECIPE_DIR%\studio_standalone"
if errorlevel 1 exit 1

cmake --build . --config Release --target install
if errorlevel 1 exit 1
