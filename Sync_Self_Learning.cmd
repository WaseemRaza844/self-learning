@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Self Learning - GitHub Sync
cd /d "%~dp0" || goto :failed

echo ==========================================================
echo             SELF-LEARNING GITHUB SYNC
echo ==========================================================
echo Repository: %CD%
echo.

where git >nul 2>&1
if errorlevel 1 (
  echo ERROR: Install Git for Windows and ensure it is in PATH.
  goto :failed
)
where powershell.exe >nul 2>&1
if errorlevel 1 (
  echo ERROR: Windows PowerShell is required to preserve empty folders.
  goto :failed
)
git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 goto :failed

set "CURRENT_BRANCH="
for /f "delims=" %%B in ('git branch --show-current') do set "CURRENT_BRANCH=%%B"
if not "%CURRENT_BRANCH%"=="main" (
  echo ERROR: Switch to the main branch before syncing.
  goto :failed
)
git remote get-url origin >nul 2>&1
if errorlevel 1 goto :failed

rem Refuse to interfere with an unfinished Git operation.
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; foreach($name in @('MERGE_HEAD','REBASE_HEAD','CHERRY_PICK_HEAD','REVERT_HEAD','rebase-merge','rebase-apply','sequencer')) { $p=git rev-parse --git-path $name; if($LASTEXITCODE -ne 0){exit 1}; if(Test-Path -LiteralPath $p){Write-Host ('Unfinished Git operation: '+$name); exit 1} }"
if errorlevel 1 goto :failed
git diff --name-only --diff-filter=U | findstr . >nul
if not errorlevel 1 (
  echo ERROR: Resolve existing conflicts before syncing.
  goto :failed
)

echo [1/6] Fetching latest GitHub changes...
git fetch origin main
if errorlevel 1 goto :failed

echo.
echo [2/6] Preserving empty local folders...
rem Walk only ordinary, non-ignored directories, never Git metadata,
rem nested repositories, symlinks or junctions. A .gitkeep is
rem created only in physically empty folders without tracked files.
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $root=(Get-Location).Path; function Walk($dir) { foreach($d in @(Get-ChildItem -LiteralPath $dir -Directory -Force)) { if($d.Name -eq '.git' -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Test-Path -LiteralPath (Join-Path $d.FullName '.git'))){continue}; $rel=$d.FullName.Substring($root.Length).TrimStart([char]92).Replace([char]92,[char]47)+'/'; git check-ignore -q -- $rel; if($LASTEXITCODE -eq 0){continue}; if($LASTEXITCODE -ne 1){throw 'git check-ignore failed'}; Walk $d.FullName; if(@(Get-ChildItem -LiteralPath $d.FullName -Force).Count -eq 0){ $tracked=@(git ls-files -- $rel); if($LASTEXITCODE -ne 0){throw 'git ls-files failed'}; if($tracked.Count -eq 0){ New-Item -ItemType File -Path (Join-Path $d.FullName '.gitkeep') | Out-Null; Write-Host ('Preserved: '+$rel) } } } }; Walk $root"
if errorlevel 1 goto :failed

echo.
echo [3/6] Staging and committing local changes...
git add -A
if errorlevel 1 goto :failed
git diff --cached --quiet
if errorlevel 2 goto :failed
if errorlevel 1 (
  git commit -m "Sync self-learning materials"
  if errorlevel 1 goto :failed
) else (
  echo No new local changes.
)

echo.
echo [4/6] Integrating remote changes without losing local files...
git merge --no-edit FETCH_HEAD
if errorlevel 1 (
  echo ERROR: Automatic merge could not finish.
  echo Run git status to inspect conflicts. Resolve them and commit,
  echo or use git merge --abort if a merge is in progress.
  goto :failed
)

echo.
echo [5/6] Pushing synchronized files to GitHub...
git push origin main
if errorlevel 1 (
  echo ERROR: Push failed. Local commits remain saved.
  echo If someone pushed during sync, run this script again.
  goto :failed
)

echo.
echo [6/6] Verifying both sides...
git fetch origin main
if errorlevel 1 goto :failed
git diff --quiet HEAD FETCH_HEAD --
if errorlevel 1 (
  echo Remote contents changed during sync. Run this script again.
  goto :failed
)
git status --short
echo.
echo ==========================================================
echo SUCCESS: Local and GitHub main have matching committed files.
echo ==========================================================
echo Check any status entries above for new local changes.
echo.
pause
exit /b 0

:failed
echo.
echo Sync stopped. Review the error above before retrying.
echo No force push or destructive reset was performed.
git status --short
echo.
pause
exit /b 1
