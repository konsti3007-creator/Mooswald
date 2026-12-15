@echo off
rem Startet Mooswinkel aus dem Projektordner, auf jedem Rechner.
rem Liest vorher neue Bilder ein: nach "git pull" fehlen sie sonst im Spiel.
setlocal
cd /d "%~dp0"
set "NAME=Godot_v4.7.2-stable_win64"
set "GODOT="
for %%D in ("build\tools" "." "%USERPROFILE%\Downloads" "%USERPROFILE%\Downloads\%NAME%.exe" "%USERPROFILE%\Desktop") do if not defined GODOT if exist "%%~D\%NAME%.exe" if not exist "%%~D\%NAME%.exe\" set "GODOT=%%~D\%NAME%.exe"
if not defined GODOT goto fehlt
tasklist /fi "imagename eq %NAME%.exe" | find /i "%NAME%" >nul && goto laeuft
echo Neue Bilder werden eingelesen. Nach einem Update dauert das ein bis zwei Minuten ...
start "" /wait "%GODOT%" --headless --path . --import
start "" "%GODOT%" --path .
exit /b 0
:laeuft
echo Mooswinkel (oder Godot) laeuft schon. Bitte zuerst dort mit "Beenden" schliessen.
pause
exit /b 1
:fehlt
echo Godot 4.7.2 wurde nicht gefunden.
echo Bitte von https://godotengine.org/download/archive/4.7.2-stable/ laden (Windows, Standard),
echo entpacken und %NAME%.exe in den Ordner build\tools legen.
pause
exit /b 1
