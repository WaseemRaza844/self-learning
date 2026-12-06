@echo off
setlocal
title Self Learning - GitHub Sync
cd /d "%~dp0"

echo ==========================================================
echo             SELF-LEARNING GITHUB SYNC
echo ==========================================================
echo Repository: %CD%
echo.

where git >nul 2>&1
if errorlevel 1 (
  echo ERROR: Git is not installed or not available in PATH.
  echo Install Git for Windows: https://git-scm.com/downloads/win
  goto :failed
)

git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 (
  echo ERROR: This folder is not a Git checkout.
  echo Clone the repository first, then run this file from its root.
  goto :failed
)

for /f "delims=" %%B in ('git branch --show-current') do set "CURRENT_BRANCH=%%B"
if not "%CURRENT_BRANCH%"=="main" (
  echo ERROR: Expected branch "main" but current branch is "%CURRENT_BRANCH%".
  echo Switch to main before syncing.
  goto :failed
)

git remote get-url origin >nul 2>&1
if errorlevel 1 (
  echo ERROR: Git remote "origin" is missing.
  goto :failed
)

git diff --name-only --diff-filter=U | findstr . >nul
if not errorlevel 1 (
  echo ERROR: Unresolved merge conflicts found.
  echo Resolve them before syncing.
  goto :failed
)

git rev-parse -q --verify REBASE_HEAD >nul 2>&1
if not errorlevel 1 (
  echo ERROR: A rebase is currently in progress.
  echo Resolve it or run: git rebase --abort
  goto :failed
)

echo [1/5] Staging all local changes...
git add -A
if errorlevel 1 goto :failed

echo.
echo [2/5] Committing local changes if needed...
git diff --cached --quiet
if errorlevel 1 (
  git commit -m "Sync self-learning materials"
  if errorlevel 1 (
    echo ERROR: Commit failed. Check Git name/email configuration.
    goto :failed
  )
) else (
  echo No uncommitted local changes.
)

echo.
echo [3/5] Fetching remote updates...
git fetch origin
if errorlevel 1 goto :failed

echo.
echo [4/5] Integrating remote changes...
git pull --rebase origin main
if errorlevel 1 (
  echo.
  echo ERROR: Could not integrate remote changes automatically.
  echo Your local commits have not been discarded.
  echo If there is a conflict, inspect git status and resolve it.
  echo Alternatively run: git rebase --abort
  echo Nothing has been pushed.
  goto :failed
)

echo.
echo [5/5] Pushing to GitHub...
git push origin main
if errorlevel 1 (
  echo ERROR: Push failed. Your local changes are still saved.
  goto :failed
)

echo.
echo ==========================================================
echo SUCCESS: Local and GitHub main are synchronized.
echo ==========================================================
git status --short
echo.
pause
exit /b 0

:failed
echo.
echo Sync stopped. Review the error above before trying again.
echo Your existing commits were not force-overwritten.
echo.
pause
exit /b 1
