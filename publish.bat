@echo off
title 博客一键发布
setlocal
cd /d "%~dp0"

rem ---------- 参数处理 ----------
rem publish.bat             双击运行，交互式输入提交信息
rem publish.bat "信息"       命令行直接带提交信息，不再询问
rem publish.bat --dry "信息" 预演模式：只 add，不 commit / push
rem 说明：状态列表按 GBK 显示，文件名中的 emoji 会显示为 ?
set DRY=0
if /i "%~1"=="--dry" set DRY=1
if /i "%~1"=="--dry" shift

rem ---------- 环境检查 ----------
git --version >nul 2>&1
if errorlevel 1 (
    echo [失败] 找不到 git 命令，请确认 git 已安装并加入 PATH。
    pause
    exit /b 1
)

echo ============================================
echo   博客一键发布（push 后由 Actions 自动部署）
echo ============================================
echo.
echo [当前更改]
git -c core.quotepath=false status -s > "%TEMP%\blog-status.tmp"
powershell -NoProfile -Command "[Console]::OutputEncoding=[System.Text.Encoding]::GetEncoding(936); Get-Content -Encoding UTF8 '%TEMP%\blog-status.tmp'"
del "%TEMP%\blog-status.tmp" >nul 2>&1
echo.

rem ---------- 提交信息 ----------
echo [提示] 提交信息里不要含英文双引号，否则脚本会报错。
set MSG=%~1
if "%MSG%"=="" (
    set /p MSG=请输入提交信息（直接回车自动生成）: 
)
if "%MSG%"=="" (
    for /f "delims=" %%i in ('powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm'"') do set MSG=update: %%i
)
echo.
echo [提交信息] %MSG%
echo.

rem ---------- add / commit ----------
git add -A
git diff --cached --quiet
if errorlevel 1 (
    echo [正在提交]
    if "%DRY%"=="1" (
        echo [dry-run] git commit -m "%MSG%"
    ) else (
        git commit -m "%MSG%"
        if errorlevel 1 (
            echo [失败] 提交失败，请检查上方报错。
            pause
            exit /b 1
        )
    )
) else (
    echo [提示] 没有需要提交的更改，跳过 commit。
)

rem ---------- push ----------
if "%DRY%"=="1" (
    echo [dry-run] git push origin main
) else (
    git push origin main
    if errorlevel 1 (
        echo [失败] push 失败，请检查网络或远程仓库。
        pause
        exit /b 1
    )
    rem 如需同时推送到备份仓库 vuepress-Blog，取消下一行注释：
    rem git push vuepress-Blog main
)

if "%DRY%"=="1" (
    echo.
    echo [dry-run] 预演结束，未执行 commit 与 push。
    pause
    exit /b 0
)

echo.
echo [完成] 已推送到 origin/main，GitHub Actions 正在自动构建部署。
start "" "https://github.com/Easton119/Easton119.github.io/actions"
pause
