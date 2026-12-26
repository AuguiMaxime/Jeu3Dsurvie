@echo off
chcp 65001 >nul
cd /d "%~dp0"
title The Forest en mieux
set "GODOT="
for %%G in ("D:\Godot\Godot_v4.7.2-stable_win64.exe" "%~dp0..\Godot\Godot_v4.7.2-stable_win64.exe" "%~dp0Godot_v4.7.2-stable_win64.exe") do if exist %%G if not defined GODOT set "GODOT=%%~G"
if not defined GODOT (
  echo Godot 4.7.2 est introuvable.
  echo Mets Godot_v4.7.2-stable_win64.exe dans ce dossier, puis relance JOUER.bat.
  pause
  exit /b 1
)
if not exist ".godot\imported" (
  echo Premier lancement : preparation des modeles 3D, environ une minute...
  "%GODOT%" --headless --path . --import >nul 2>&1
)
start "" "%GODOT%" --path .
