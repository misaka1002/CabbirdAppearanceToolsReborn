@echo off
setlocal EnableExtensions
cd /d "%~dp0"

rem ===========================================================================
rem  CabbirdAppearanceToolsReborn - Windows one-click build
rem  Usage:
rem    build.cmd [vs2022^|vs2026] [package] [C:\path\to\CabbirdSDK-prefix]
rem
rem  SDK location (in order):
rem    1. optional positional argument: SDK prefix dir containing
rem       lib\cmake\CabbirdSDK\CabbirdSDKConfig.cmake
rem    2. environment variable CABBIRD_SDK_ROOT (same prefix layout)
rem    3. CMake default search paths / CMAKE_PREFIX_PATH
rem
rem  "package" additionally runs packaging\package.ps1 to produce
rem  dist\com.community.appearance-tools-1.6.0.zip and dist\AppearanceToolsReborn\.
rem ===========================================================================

set "PRESET=windows-vs2022"
set "BUILD_PRESET=windows-vs2022-relwithdebinfo"
set "BUILD_DIR=%~dp0.build\windows-vs2022"
set "DO_PACKAGE=0"
set "SDK_DIR="

:parse
if "%~1"=="" goto :find_cmake
if /i "%~1"=="package" set "DO_PACKAGE=1" & shift & goto :parse
if /i "%~1"=="vs2026" set "PRESET=windows-vs2026" & set "BUILD_PRESET=windows-vs2026-relwithdebinfo" & set "BUILD_DIR=%~dp0.build\windows-vs2026" & shift & goto :parse
if /i "%~1"=="vs2022" shift & goto :parse
if exist "%~1\lib\cmake\CabbirdSDK\CabbirdSDKConfig.cmake" set "SDK_DIR=%~1"
shift
goto :parse

:find_cmake
set "CMAKE=cmake"
where cmake >nul 2>nul
if not errorlevel 1 goto :detect_vs
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" goto :missing_cmake
for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%i"
if not defined VSROOT goto :missing_cmake
set "CMAKE=%VSROOT%\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
if not exist "%CMAKE%" goto :missing_cmake

:detect_vs
rem Prefer VS2026 only when the installed CMake actually knows its generator name.
if not "%PRESET%"=="windows-vs2022" goto :run
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "VSMAJOR="
if exist "%VSWHERE%" (
    for /f "usebackq tokens=1 delims=." %%a in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationVersion`) do set "VSMAJOR=%%a"
)
if not defined VSMAJOR goto :run
if %VSMAJOR% LSS 18 goto :run
"%CMAKE%" --help > "%TEMP%\cabbird-at-generators.txt" 2>nul
findstr /c:"Visual Studio 18 2026" "%TEMP%\cabbird-at-generators.txt" >nul 2>nul
if errorlevel 1 goto :run
del "%TEMP%\cabbird-at-generators.txt" >nul 2>nul
set "PRESET=windows-vs2026"
set "BUILD_PRESET=windows-vs2026-relwithdebinfo"
set "BUILD_DIR=%~dp0.build\windows-vs2026"

:run
set "SDK_ARG="
if defined SDK_DIR set "SDK_ARG=-DCabbirdSDK_DIR=%SDK_DIR%\lib\cmake\CabbirdSDK"
if not defined SDK_DIR if defined CABBIRD_SDK_ROOT set "SDK_ARG=-DCabbirdSDK_DIR=%CABBIRD_SDK_ROOT%\lib\cmake\CabbirdSDK"

echo [build.cmd] Configure preset: %PRESET%
"%CMAKE%" --preset %PRESET% %SDK_ARG%
if errorlevel 1 exit /b %errorlevel%

echo [build.cmd] Build preset: %BUILD_PRESET%
"%CMAKE%" --build --preset %BUILD_PRESET% --parallel
if errorlevel 1 exit /b %errorlevel%

echo [build.cmd] Built package folder: %BUILD_DIR%\packages\AppearanceToolsReborn
if "%DO_PACKAGE%"=="1" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0packaging\package.ps1" -BuildDir "%BUILD_DIR%"
    if errorlevel 1 exit /b %errorlevel%
)
echo [build.cmd] Done.
exit /b 0

:missing_cmake
echo CMake was not found. Install CMake 3.22+ or the Visual Studio C++ workload.
exit /b 2
