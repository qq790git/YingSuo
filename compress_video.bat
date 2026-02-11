@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo ============================================
echo         Video Compression Tool (FFmpeg)
echo ============================================
echo.

set "SCRIPT_DIR=%~dp0"
set "FFMPEG=%SCRIPT_DIR%ffmpeg.exe"

if not exist "%FFMPEG%" (
    echo [Error] ffmpeg.exe not found
    pause
    exit /b 1
)

set "TARGET_FPS=24"
set "CRF=23"
set "PRESET=slow"
set "OUTPUT_DIR=compressed"

echo Current Settings:
echo   - Target FPS: %TARGET_FPS% fps
echo   - CRF: %CRF% (0-51, lower is better quality, recommend 18-28)
echo   - Preset: %PRESET% (slower = better quality)
echo   - Output Directory: %OUTPUT_DIR%
echo.

if "%~1"=="" (
    echo Usage:
    echo   1. Drag video files onto this script
    echo   2. Or run: %~nx0 "video_path"
    echo.
    echo Supported: mp4, avi, mkv, mov, wmv, flv, webm, m4v, ts, mts
    echo.
    
    set /p "BATCH_MODE=Process all videos in current directory and subdirectories? (Y/N): "
    if /i "!BATCH_MODE!"=="Y" (
        goto :batch_process
    ) else (
        pause
        exit /b 0
    )
)

:process_single
set "INPUT_FILE=%~1"
set "INPUT_DIR=%~dp1"
set "INPUT_NAME=%~n1"
set "INPUT_EXT=%~x1"

set "OUT_DIR=%SCRIPT_DIR%%OUTPUT_DIR%"
if not exist "!OUT_DIR!" mkdir "!OUT_DIR!"

set "OUTPUT_FILE=!OUT_DIR!\%INPUT_NAME%%INPUT_EXT%"

echo Processing: %INPUT_FILE%
echo Output: %OUTPUT_FILE%
echo.

echo Analyzing source video...
"%SCRIPT_DIR%ffprobe.exe" -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,bit_rate -of default=noprint_wrappers=1 "%INPUT_FILE%"
echo.

echo Starting compression...
echo.

"%FFMPEG%" -i "%INPUT_FILE%" -c:v libx264 -preset %PRESET% -crf %CRF% -r %TARGET_FPS% -c:a aac -b:a 128k -movflags +faststart -y "%OUTPUT_FILE%"

if %errorlevel% equ 0 (
    echo.
    echo [Success] Compression complete!
    echo Output: %OUTPUT_FILE%
    
    for %%A in ("%INPUT_FILE%") do set "SIZE_BEFORE=%%~zA"
    for %%A in ("%OUTPUT_FILE%") do set "SIZE_AFTER=%%~zA"
    
    set /a "SIZE_BEFORE_MB=!SIZE_BEFORE! / 1048576"
    set /a "SIZE_AFTER_MB=!SIZE_AFTER! / 1048576"
    
    echo.
    echo File size comparison:
    echo   Original: !SIZE_BEFORE_MB! MB
    echo   Compressed: !SIZE_AFTER_MB! MB
) else (
    echo.
    echo [Error] Compression failed
)

shift
if not "%~1"=="" goto :process_single

echo.
pause
exit /b 0

:batch_process
echo.
echo Scanning for video files in current directory and subdirectories...
echo.

set "BASE_DIR=%CD%"
set "OUT_BASE=%BASE_DIR%\%OUTPUT_DIR%"

if not exist "%OUT_BASE%" mkdir "%OUT_BASE%"

set "COUNT=0"
set "SUCCESS=0"
set "FAILED=0"

for /r "%BASE_DIR%" %%F in (*.mp4 *.avi *.mkv *.mov *.wmv *.flv *.webm *.m4v *.ts *.mts) do (
    set "FILE_PATH=%%F"
    set "FILE_DIR=%%~dpF"
    set "FILE_NAME=%%~nxF"
    
    echo !FILE_PATH! | findstr /i "\\%OUTPUT_DIR%\\" >nul
    if errorlevel 1 (
        set /a "COUNT+=1"
        echo [!COUNT!] Found: %%F
        
        set "REL_DIR=!FILE_DIR:%BASE_DIR%\=!"
        
        if "!REL_DIR!"=="!FILE_DIR!" (
            set "REL_DIR="
        )
        
        if "!REL_DIR!"=="" (
            set "OUT_DIR=%OUT_BASE%"
        ) else (
            set "OUT_DIR=%OUT_BASE%\!REL_DIR!"
        )
        
        set "OUT_DIR=!OUT_DIR:~0,-1!"
        
        if not exist "!OUT_DIR!" mkdir "!OUT_DIR!"
        
        set "OUT_PATH=!OUT_DIR!\!FILE_NAME!"
        
        echo     Compressing...
        echo     Output: !OUT_PATH!
        
        "%FFMPEG%" -i "%%F" -c:v libx264 -preset %PRESET% -crf %CRF% -r %TARGET_FPS% -c:a aac -b:a 128k -movflags +faststart -y "!OUT_PATH!"
        
        if !errorlevel! equ 0 (
            set /a "SUCCESS+=1"
            echo     [Success]
        ) else (
            set /a "FAILED+=1"
            echo     [Failed] Compression error
        )
        echo.
    )
)

if %COUNT% equ 0 (
    echo No video files found
) else (
    echo.
    echo ============================================
    echo Batch processing complete!
    echo   Total: %COUNT% files
    echo   Success: %SUCCESS% files
    echo   Failed: %FAILED% files
    echo   Output directory: %OUT_BASE%
    echo ============================================
)

echo.
pause
exit /b 0
