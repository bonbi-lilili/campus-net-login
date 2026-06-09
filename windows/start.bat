@echo off
chcp 65001 >nul
echo ==========================================
echo    校园网自动登录程序
echo ==========================================
echo.

if not exist "%~dp0config.json" (
    echo 首次运行，启动配置向导...
    echo.
    python "%~dp0campus_net_login.py" --setup
    echo.
    echo 配置完成，按任意键启动...
    pause >nul
)

python "%~dp0campus_net_login.py"
pause
