@echo off
setlocal

set ROOT=%~dp0..
set BUILD=%ROOT%\build

echo === Masterclass Chat - Build Script ===
echo.

if not exist "%BUILD%" (
    echo Creating build directory...
    mkdir "%BUILD%"
)

cd /d "%BUILD%"

echo Configuring with CMake (first run downloads dependencies)...
cmake .. -G "Visual Studio 17 2022" -A x64
if errorlevel 1 (
    echo.
    echo CMake configuration failed. Check that Visual Studio 2022 is installed
    echo with the "Desktop development with C++" workload.
    pause
    exit /b 1
)

echo.
echo Building Debug configuration...
cmake --build . --config Debug
if errorlevel 1 (
    echo.
    echo Build failed. See errors above.
    pause
    exit /b 1
)

echo.
echo Build succeeded!
echo Executable: %BUILD%\Debug\chat_server.exe
echo.
echo To run:  cd build\Debug  then  chat_server.exe
echo Then open http://localhost:8080 in a browser.
echo.
pause
