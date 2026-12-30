@echo off
setlocal
set MODE=%1
if "%MODE%"=="" set MODE=release

if exist "third_party\steamworks\redistributable_bin\win64\steam_api64.dll" (
    copy /Y "third_party\steamworks\redistributable_bin\win64\steam_api64.dll" "steam_api64.dll" >nul
    echo [STEAM] Found steam_api64.dll
) else (
    echo [STEAM] steam_api64.dll not found in third_party\steamworks\ ^(running in UDP/LAN co-op mode^)
)

if "%MODE%"=="debug" (
    odin build src -debug -out:brocalypse_now.exe
) else (
    odin build src -o:speed -out:brocalypse_now.exe
)
if %ERRORLEVEL% NEQ 0 exit /b %ERRORLEVEL%
echo [BUILD] Success: brocalypse_now.exe
