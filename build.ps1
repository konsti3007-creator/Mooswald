param(
    [Parameter(Mandatory = $true)][string]$GodotConsole,
    [string]$GodotBinary
)
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
if (-not $GodotBinary) {
    $GodotBinary = $GodotConsole.Replace('_console.exe', '.exe')
}
if (-not (Test-Path -LiteralPath $GodotConsole)) { throw 'Godot-Konsole nicht gefunden.' }
if (-not (Test-Path -LiteralPath $GodotBinary)) { throw 'Godot-Binary nicht gefunden.' }
$oldAppData = $env:APPDATA
function Invoke-Godot([string[]]$EngineArguments, [string]$LogFile) {
    # Windows PowerShell wraps native stderr as error records even when the
    # engine exits successfully. Judge by exit code and script-error output.
    $ErrorActionPreference = 'Continue'
    & $GodotConsole @EngineArguments *> $LogFile
    $engineExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($engineExit -ne 0 -or (Select-String -LiteralPath $LogFile -Pattern 'SCRIPT ERROR|Parse Error' -Quiet)) {
        throw "Godot fehlgeschlagen, siehe $LogFile."
    }
}
try {
    $env:APPDATA = Join-Path $projectRoot '.runtime'
    $buildDir = Join-Path $projectRoot 'build'
    $distDir = Join-Path $projectRoot 'dist'
    $windowsDir = Join-Path $distDir 'Mooswinkel-Windows'
    New-Item -ItemType Directory -Path $buildDir,$distDir,$windowsDir,$env:APPDATA -Force | Out-Null
    Invoke-Godot -EngineArguments @('--headless','--path',$projectRoot,'--editor','--import','--quit') -LogFile (Join-Path $buildDir 'import.log')
    foreach ($test in @('suite','expansion','residents_test','endless_test','phase2_test','phase4_test','progress_test','society_test','umgebung_test','ernte_test','angel_test','minispiele_test','auswahl_test','saat_test','leute_test','anliegen_test','projekte_test','mitte_test','wetter_test','leitfaden_test','bilanz_test','feste_test','nachbarn_test','familien_test','alter_test','campaign','runtime','perf','licenses')) {
        Invoke-Godot -EngineArguments @('--headless','--path',$projectRoot,'--script',"res://tests/$test.gd") -LogFile (Join-Path $buildDir "$test.log")
    }
    # Regular release export when the export templates are installed (small
    # player binary); otherwise the editor binary plus the exported pack.
    $templates = Join-Path $oldAppData 'Godot\export_templates\4.7.2.stable\windows_release_x86_64.exe'
    if (Test-Path -LiteralPath $templates) {
        $env:APPDATA = $oldAppData  # the engine looks for templates in the real profile
        try { Invoke-Godot -EngineArguments @('--headless','--path',$projectRoot,'--export-release','Windows Desktop',(Join-Path $windowsDir 'Mooswinkel.exe')) -LogFile (Join-Path $buildDir 'export.log') }
        finally { $env:APPDATA = Join-Path $projectRoot '.runtime' }
        if (-not (Test-Path -LiteralPath (Join-Path $windowsDir 'Mooswinkel.pck'))) { throw 'Export hat kein PCK erzeugt.' }
    } else {
        Invoke-Godot -EngineArguments @('--headless','--path',$projectRoot,'--export-pack','Windows Desktop',(Join-Path $buildDir 'Mooswinkel.pck')) -LogFile (Join-Path $buildDir 'export.log')
        Copy-Item -LiteralPath $GodotBinary -Destination (Join-Path $windowsDir 'Mooswinkel.exe') -Force
        Copy-Item -LiteralPath (Join-Path $buildDir 'Mooswinkel.pck') -Destination $windowsDir -Force
    }
    # Per-user installer without admin rights: copies the game and adds a start menu and desktop shortcut.
    @'
@echo off
set "ZIEL=%LOCALAPPDATA%\Programs\Mooswinkel"
echo Mooswinkel wird nach "%ZIEL%" kopiert ...
if not exist "%ZIEL%" mkdir "%ZIEL%"
copy /Y "%~dp0Mooswinkel.exe" "%ZIEL%\" >nul || goto fehler
copy /Y "%~dp0Mooswinkel.pck" "%ZIEL%\" >nul || goto fehler
copy /Y "%~dp0README.md" "%ZIEL%\" >nul
copy /Y "%~dp0GODOT-LICENSE.txt" "%ZIEL%\" >nul
copy /Y "%~dp0GODOT-THIRD-PARTY.json" "%ZIEL%\" >nul
copy /Y "%~dp0Deinstallieren.cmd" "%ZIEL%\" >nul
powershell -NoProfile -Command "foreach ($f in 'Programs','Desktop') { $s=(New-Object -ComObject WScript.Shell).CreateShortcut([IO.Path]::Combine([Environment]::GetFolderPath($f),'Mooswinkel.lnk')); $s.TargetPath=[IO.Path]::Combine($env:LOCALAPPDATA,'Programs\Mooswinkel\Mooswinkel.exe'); $s.WorkingDirectory=[IO.Path]::Combine($env:LOCALAPPDATA,'Programs\Mooswinkel'); $s.Save() }" || goto fehler
echo Fertig. Mooswinkel steht jetzt im Startmenue und auf dem Desktop. Spielstaende bleiben bei Updates erhalten.
pause
exit /b 0
:fehler
echo Die Installation ist fehlgeschlagen. Das Spiel laesst sich auch direkt aus diesem Ordner starten.
pause
exit /b 1
'@ | Set-Content -LiteralPath (Join-Path $windowsDir 'Installieren.cmd') -Encoding Ascii
    @'
@echo off
echo Mooswinkel wird entfernt. Spielstaende unter %%APPDATA%%\Godot\app_userdata bleiben erhalten.
del "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Mooswinkel.lnk" 2>nul
powershell -NoProfile -Command "Remove-Item -LiteralPath ([IO.Path]::Combine([Environment]::GetFolderPath('Desktop'),'Mooswinkel.lnk')) -ErrorAction SilentlyContinue"
cd /d "%TEMP%"
start "" /b cmd /c "timeout /t 1 >nul & rmdir /s /q "%LOCALAPPDATA%\Programs\Mooswinkel""
'@ | Set-Content -LiteralPath (Join-Path $windowsDir 'Deinstallieren.cmd') -Encoding Ascii
    Copy-Item -LiteralPath (Join-Path $projectRoot 'README.md') -Destination $windowsDir -Force
    Copy-Item -LiteralPath (Join-Path $projectRoot 'docs/GODOT-LICENSE.txt'),(Join-Path $projectRoot 'docs/GODOT-THIRD-PARTY.json') -Destination $windowsDir -Force
    @'
@echo off
start "" "%~dp0Mooswinkel.exe" --main-pack "%~dp0Mooswinkel.pck"
'@ | Set-Content -LiteralPath (Join-Path $windowsDir 'Start-Mooswinkel.cmd') -Encoding Ascii
    Compress-Archive -Path (Join-Path $windowsDir '*') -DestinationPath (Join-Path $distDir 'Mooswinkel-Windows.zip') -Force
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $sourceZip = Join-Path $distDir 'Mooswinkel-Quellprojekt.zip'
    $stream = [IO.File]::Open($sourceZip, [IO.FileMode]::Create)
    $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create)
    try {
        Get-ChildItem -LiteralPath $projectRoot -File -Recurse | ForEach-Object {
            $relative = $_.FullName.Substring($projectRoot.Length + 1).Replace('\','/')
            if ($relative -notmatch '^(\.godot|\.runtime[^/]*|build|dist|archive)/' -and $relative -notmatch '\.import$') {
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, "Mooswinkel/$relative", [IO.Compression.CompressionLevel]::Optimal) | Out-Null
            }
        }
    }
    finally { $archive.Dispose(); $stream.Dispose() }
    Get-FileHash -LiteralPath $sourceZip,(Join-Path $distDir 'Mooswinkel-Windows.zip') | Format-Table Hash,Path -AutoSize
}
finally { $env:APPDATA = $oldAppData }


