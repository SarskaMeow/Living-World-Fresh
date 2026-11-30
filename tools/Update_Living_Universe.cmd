@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Living Universe - One Folder GitHub Updater

rem Use only the new Living-World-Fresh project, never the old broken experiments.
rem This script does not force-reset, delete, or overwrite a non-Git project folder.
set "REPO_URL=https://github.com/SarskaMeow/Living-World-Fresh.git"
set "BASE_DIR=%USERPROFILE%\Documents\Living Universe"
set "GAME_DIR=%BASE_DIR%\Living-World-Fresh"
set "LU_GAME_DIR=%GAME_DIR%"
set "GIT="

for %%G in (git.exe) do if not "%%~$PATH:G"=="" set "GIT=%%~$PATH:G"
if not defined GIT if exist "%ProgramFiles%\Git\cmd\git.exe" set "GIT=%ProgramFiles%\Git\cmd\git.exe"
if not defined GIT for /d %%D in ("%LOCALAPPDATA%\GitHubDesktop\app-*") do if exist "%%~fD\resources\app\git\cmd\git.exe" set "GIT=%%~fD\resources\app\git\cmd\git.exe"

if not defined GIT (
  echo Git was not found. Install Git for Windows from git-scm.com.
  echo You do NOT need to open GitHub Desktop.
  goto fail
)

echo.
echo ===============================================
echo    LIVING UNIVERSE - SAME PROJECT UPDATER
echo ===============================================
echo.
echo Save and CLOSE GDevelop before continuing.
echo Permanent project folder:
echo   %GAME_DIR%
echo.
choice /C YN /N /M "Is GDevelop closed? [Y/N]: "
if errorlevel 2 goto done

if not exist "%GAME_DIR%\.git" (
  if exist "%GAME_DIR%" (
    echo The destination folder exists but is not a Git checkout.
    echo No files were changed. Do not remove any project folders.
    goto fail
  )
  if not exist "%BASE_DIR%" mkdir "%BASE_DIR%"
  if errorlevel 1 goto fail
  echo Creating the ONE permanent project folder...
  "%GIT%" clone --branch main --single-branch "%REPO_URL%" "%GAME_DIR%"
  if errorlevel 1 goto fail
)

"%GIT%" -C "%GAME_DIR%" remote get-url origin | findstr /I /C:"SarskaMeow/Living-World-Fresh" >nul
if errorlevel 1 (
  echo This folder points to another repository. No update applied.
  goto fail
)

rem GDevelop may touch the project JSON even during routine editing.
rem A dirty working tree must NEVER be force-reset or silently overwritten.
rem Offer an explicit, recoverable Git stash, then perform the normal fast-forward update.
set "STATUS_FILE=%TEMP%\LivingUniverseGit_%RANDOM%_%RANDOM%.tmp"
"%GIT%" -C "%GAME_DIR%" status --porcelain > "%STATUS_FILE%"
if errorlevel 1 (
  del /q "%STATUS_FILE%" >nul 2>&1
  echo Could not read local Git changes.
  goto fail
)

set "HAVE_CHANGES=0"
for %%F in ("%STATUS_FILE%") do if %%~zF GTR 0 set "HAVE_CHANGES=1"
del /q "%STATUS_FILE%" >nul 2>&1

if "%HAVE_CHANGES%"=="1" (
  echo.
  echo GDevelop has made local changes since the last update.
  echo We can SAVE them inside Git as a recoverable backup.
  echo Then the new GitHub version can be downloaded safely.
  echo This does NOT delete your changes: they remain in Git's stash.
  echo NOTE: saved local edits are not automatically merged into the updated game.
  echo.
  choice /C YN /N /M "Back up local changes and update? [Y/N]: "
  if errorlevel 2 (
    echo No changes were made.
    goto done
  )
  echo.
  echo Saving local changes as a backup...
  "%GIT%" -C "%GAME_DIR%" stash push --include-untracked -m "Living Universe automatic pre-update backup"
  if errorlevel 1 (
    echo Could not back up local changes. The update has been cancelled.
    goto fail
  )
  "%GIT%" -C "%GAME_DIR%" diff --quiet
  if errorlevel 1 (
    echo Tracked local changes remain after backup. Stopping safely.
    goto fail
  )
  echo Backup saved. You can recover it later with Git stash.
  echo.
)

echo.
echo Checking GitHub for changes...
"%GIT%" -C "%GAME_DIR%" pull --ff-only origin main
if errorlevel 1 (
  echo Git could not safely apply this update. No forced reset was made.
  goto fail
)

if not exist "%GAME_DIR%\living world meow - Fresh.json" (
  echo The expected GDevelop project JSON is missing.
  goto fail
)

echo.
echo Checking all project resource paths...
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $root=$env:LU_GAME_DIR; $p=Join-Path $root 'living world meow - Fresh.json'; $o=Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json; $r=@($o.resources.resources); $missing=@($r | Where-Object { $_.file -and -not (Test-Path -LiteralPath (Join-Path $root $_.file) -PathType Leaf) }); Write-Host ('Resources present: ' + ($r.Count-$missing.Count) + ' / ' + $r.Count); if($missing.Count -gt 0){ Write-Host ('Missing resources: ' + $missing.Count); $missing | Select-Object -First 8 | ForEach-Object { Write-Host ('  ' + $_.file) }; Write-Host 'GitHub does not yet have all the assets. Do not open this copy in GDevelop.'; exit 2 }; Write-Host 'All resource paths exist. The project is ready for a GDevelop preview.'; exit 0"
if errorlevel 1 goto fail

echo.
echo SUCCESS. Open this exact project in GDevelop:
echo   %GAME_DIR%\living world meow - Fresh.json
echo.
echo When GitHub is updated: close GDevelop and run this updater again.
goto done

:fail
echo.
echo Update NOT completed. Your old project folders were not touched.

:done
echo.
pause
endlocal
