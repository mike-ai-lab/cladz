@echo off
echo ================================================================
echo CladzPro Professional AutoCAD Cladding Tool - Quick Installer
echo ================================================================
echo.
echo This will copy CladzPro files to your AutoCAD support directory
echo and provide instructions for completing the installation.
echo.
pause

echo.
echo Detecting AutoCAD installation...

REM Try to find AutoCAD support directory
set ACAD_SUPPORT=""
if exist "%APPDATA%\Autodesk\AutoCAD 2024\R24.3\enu\Support" set ACAD_SUPPORT=%APPDATA%\Autodesk\AutoCAD 2024\R24.3\enu\Support
if exist "%APPDATA%\Autodesk\AutoCAD 2023\R24.2\enu\Support" set ACAD_SUPPORT=%APPDATA%\Autodesk\AutoCAD 2023\R24.2\enu\Support
if exist "%APPDATA%\Autodesk\AutoCAD 2022\R24.1\enu\Support" set ACAD_SUPPORT=%APPDATA%\Autodesk\AutoCAD 2022\R24.1\enu\Support
if exist "%APPDATA%\Autodesk\AutoCAD 2021\R24.0\enu\Support" set ACAD_SUPPORT=%APPDATA%\Autodesk\AutoCAD 2021\R24.0\enu\Support

if %ACAD_SUPPORT%=="" (
    echo AutoCAD support directory not found automatically.
    echo Please manually copy CladzPro files to your AutoCAD support directory.
    echo.
    echo Typical locations:
    echo %APPDATA%\Autodesk\AutoCAD [VERSION]\[BUILD]\enu\Support
    echo.
    pause
    goto :manual_install
)

echo Found AutoCAD support directory: %ACAD_SUPPORT%
echo.

REM Create CladzPro directory
set CLADZPRO_DIR=%ACAD_SUPPORT%\CladzPro
if not exist "%CLADZPRO_DIR%" mkdir "%CLADZPRO_DIR%"

echo Copying CladzPro files...
copy "CladzPro.lsp" "%CLADZPRO_DIR%\" >nul
copy "CladzPro_Enhanced.lsp" "%CLADZPRO_DIR%\" >nul
copy "CladzPro.dcl" "%CLADZPRO_DIR%\" >nul
copy "CladzPro_Installer.lsp" "%CLADZPRO_DIR%\" >nul
copy "CladzPro_Professional_Documentation.md" "%CLADZPRO_DIR%\" >nul

echo.
echo ================================================================
echo CladzPro files copied successfully!
echo ================================================================
echo.
echo Installation directory: %CLADZPRO_DIR%
echo.
echo NEXT STEPS:
echo 1. Start AutoCAD
echo 2. Type: APPLOAD
echo 3. Browse to: %CLADZPRO_DIR%
echo 4. Load: CladzPro_Enhanced.lsp
echo 5. Type: CLADZPRO-DCL to start!
echo.
echo OPTIONAL STEPS:
echo 1. Add CladzPro directory to AutoCAD support file search path
echo 2. Add CladzPro_Enhanced.lsp to startup suite for automatic loading
echo 3. Use CUI command to create custom toolbar
echo.
echo For complete installation with presets and toolbar integration:
echo 1. Load CladzPro_Installer.lsp in AutoCAD
echo 2. Type: CLADZPRO-INSTALL
echo.
goto :end

:manual_install
echo.
echo MANUAL INSTALLATION INSTRUCTIONS:
echo ================================
echo.
echo 1. Copy these files to your AutoCAD support directory:
echo    - CladzPro.lsp
echo    - CladzPro_Enhanced.lsp
echo    - CladzPro.dcl
echo    - CladzPro_Installer.lsp
echo.
echo 2. In AutoCAD, type APPLOAD and load CladzPro_Enhanced.lsp
echo.
echo 3. Type CLADZPRO-DCL to start using CladzPro!
echo.

:end
echo ================================================================
echo CladzPro Professional - Ready to use!
echo ================================================================
echo.
echo Commands:
echo   CLADZPRO-DCL     - Professional dialog interface
echo   CLADZPRO-QUICK   - Quick layout
echo   CLADZPRO-PRESETS - Preset management
echo   CLADZPRO-INFO    - Information
echo.
echo For help and documentation, see:
echo CladzPro_Professional_Documentation.md
echo.
pause