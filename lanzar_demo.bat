@echo off
REM Industrial Factory Simulator - lanza la pasarela PLC <-> Godot
REM Requisitos: UN solo OpenPLC Runtime en marcha con 01_marcha_paro cargado.
cd /d "%~dp0"
title Pasarela PLC - Godot (ws://127.0.0.1:8765)
echo Pasarela PLC (Modbus 502) ^<-^> Godot (WebSocket 8765). Cierra esta ventana para pararla.
"python\.venv\Scripts\python.exe" "python\gateway\gateway.py"
pause
