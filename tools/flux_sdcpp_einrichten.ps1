# Richtet FLUX.2 klein 4B mit stable-diffusion.cpp (Vulkan) unter
# .runtime\flux\sdcpp ein: Programm und drei Modelldateien, zusammen etwa 9 GB.
# Alles frei unter Apache 2.0, keine Anmeldung noetig. Vorhandene Dateien
# werden nicht erneut geladen.
$ErrorActionPreference = 'Stop'
$sd = Join-Path $PSScriptRoot '..\.runtime\flux\sdcpp'
foreach ($d in 'bin', 'models', 'out', 'prompts', 'refs') { New-Item -ItemType Directory -Force (Join-Path $sd $d) | Out-Null }
$release = 'master-1203-da1c031'
if (-not (Test-Path "$sd\bin\sd-cli.exe")) {
  $zip = "$sd\sd-vulkan.zip"
  curl.exe -fL -o $zip "https://github.com/leejet/stable-diffusion.cpp/releases/download/$release/sd-master-da1c031-bin-win-vulkan-x64.zip"
  Expand-Archive -Force $zip "$sd\bin"
  Remove-Item $zip
}
$hf = 'https://huggingface.co'
$files = [ordered]@{
  'flux-2-klein-4b-Q8_0.gguf' = "$hf/leejet/FLUX.2-klein-4B-GGUF/resolve/main/flux-2-klein-4b-Q8_0.gguf"
  'flux2-vae.safetensors'     = "$hf/Comfy-Org/Flux-2-Klein-4B/resolve/main/split_files/vae/flux2-vae.safetensors"
  'Qwen3-4B-Q8_0.gguf'        = "$hf/unsloth/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q8_0.gguf"
}
foreach ($f in $files.Keys) {
  Write-Host "Lade $f ..."
  curl.exe -fL -C - -o "$sd\models\$f" $files[$f]
  if ($LASTEXITCODE -ne 0) { throw "Download fehlgeschlagen: $f" }
}
# Vorbild: das Waldhaeuschen aus dem Spiel auf dunklem Grund.
$ref = "$sd\refs\vorbild_waldhaus.png"
if (-not (Test-Path $ref)) {
  Add-Type -AssemblyName System.Drawing
  $src = [Drawing.Image]::FromFile((Resolve-Path (Join-Path $PSScriptRoot '..\assets\painted\haus\Haus.png')))
  $bmp = New-Object Drawing.Bitmap 768, 768
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.Clear([Drawing.Color]::FromArgb(18, 20, 18))
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.DrawImage($src, 0, 0, 768, 768)
  $bmp.Save($ref, [Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose(); $src.Dispose()
}
Write-Host "Fertig: $sd"
