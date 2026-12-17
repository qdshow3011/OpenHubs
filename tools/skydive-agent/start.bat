@echo off
rem Skydive desktop agent launcher (Windows).
rem Binds LAN by default: remote control is cross-machine by definition.
rem Keep this PC on a trusted LAN/VPN only; never port-forward 8765.
cd /d %~dp0
where py >nul 2>nul
if %errorlevel%==0 (
  py skydive_agent.py --lan %*
) else (
  python skydive_agent.py --lan %*
)
pause
