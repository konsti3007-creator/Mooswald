@echo off
rem Mooswinkel-Bild mit Flux erzeugen: auf der Intel-Arc-Grafikkarte ueber
rem OpenVINO, sonst ueber stable-diffusion.cpp (Vulkan, z. B. AMD Radeon).
rem Doppelklick: fragt nach Namen, Modell, Vorlage und Varianten, oeffnet den
rem Prompt im Editor und zeigt danach den Ordner mit den Bildern.
setlocal
set "OV=%~dp0.runtime\flux\ov"
set "PY=%OV%\..\ComfyUI_windows_portable\python_embeded\python.exe"
set "SD=%~dp0.runtime\flux\sdcpp"
set "WEG=ov"
if not exist "%OV%\gen_klein.py" set "WEG=sd"
if "%WEG%"=="sd" if not exist "%SD%\models\Qwen3-4B-Q8_0.gguf" (
  echo Flux ist auf diesem Rechner nicht eingerichtet.
  echo Einrichten mit: powershell -ExecutionPolicy Bypass -File tools\flux_sdcpp_einrichten.ps1
  pause
  exit /b 1
)
if "%WEG%"=="sd" set "OV=%SD%"
echo.
echo  Mooswinkel - Bild erzeugen (Flux, Grafikkarte)
echo.
set "NAME="
set /p "NAME=Name fuer das Bild (ohne Leerzeichen, z. B. muehle): "
if "%NAME%"=="" (
  echo Kein Name angegeben.
  pause
  exit /b 1
)
echo.
set "WAHL=1"
if "%WEG%"=="sd" (
  echo   Modell: FLUX.2 klein ueber Vulkan. Kann ein Vorbild-Bild benutzen.
) else (
  echo   1 = FLUX.2 klein (Standard^): detailreich, kann ein Vorbild-Bild benutzen.
  echo   2 = FLUX.1 schnell: nur fuer einfache Sachen, ohne Vorbild.
  set /p "WAHL=Modell [Eingabe = 1]: "
)
set "VORBILD="
if not "%WAHL%"=="2" (
  echo.
  echo Vorbild-Bild: Eingabe = das Waldhaeuschen, "ohne" = kein Vorbild,
  echo oder den Pfad zu einem eigenen Bild einfuegen.
  set /p "VORBILD=Vorbild [Eingabe = Waldhaeuschen]: "
)
if "%VORBILD%"=="" set "VORBILD=%OV%\refs\vorbild_waldhaus.png"
set "SEEDS=1,2"
set /p "SEEDS=Varianten als Zahlen mit Komma [Eingabe = 1,2]: "
if not exist "%OV%\prompts" mkdir "%OV%\prompts"
set "PROMPT=%OV%\prompts\%NAME%.txt"
if not exist "%PROMPT%" (
  >"%PROMPT%" echo The same enchanted fantasy cottage art style, same lighting, same level of detail, same rocky mossy island base and dark background, but the building is now a bakery: a glowing bread oven, baskets of bread, flour sacks. No water wheel, no waterfall.
)
echo.
echo Der Editor oeffnet sich jetzt. Prompt auf Englisch hineinschreiben oder
echo einfuegen, speichern (Strg+S) und den Editor schliessen.
notepad "%PROMPT%"
echo.
echo Erzeuge "%NAME%" mit den Varianten %SEEDS%. Das Fenster offen lassen ...
echo.
set "PS=powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\bild_sdcpp.ps1""
if "%WEG%"=="sd" (
  if /i "%VORBILD%"=="ohne" (
    %PS% -Name "%NAME%" -Seeds "%SEEDS%" -PromptFile "%PROMPT%"
  ) else (
    %PS% -Name "%NAME%" -Seeds "%SEEDS%" -PromptFile "%PROMPT%" -Ref "%VORBILD%"
  )
) else if "%WAHL%"=="2" (
  "%PY%" -s "%OV%\gen.py" "%NAME%" %SEEDS% "%PROMPT%"
) else if /i "%VORBILD%"=="ohne" (
  "%PY%" -s "%OV%\gen_klein.py" "%NAME%" %SEEDS% "%PROMPT%"
) else (
  set "MOOS_VAE_DEVICE=CPU"
  "%PY%" -s "%OV%\gen_klein.py" "%NAME%" %SEEDS% "%PROMPT%" --ref "%VORBILD%"
)
if errorlevel 1 (
  echo.
  echo Das hat nicht geklappt. Die Meldung oben nennt den Grund.
  pause
  exit /b 1
)
explorer "%OV%\out"
echo.
echo Fertig. Die Bilder heissen %NAME%_Zahl.png und liegen im geoeffneten Ordner.
pause
