# Mooswinkel-Bild mit FLUX.2 klein 4B ueber stable-diffusion.cpp (Vulkan).
# Laeuft auf jeder Grafikkarte mit Vulkan, z. B. AMD Radeon. Wird von
# Bild-erzeugen.cmd aufgerufen; Einrichtung: tools/flux_sdcpp_einrichten.ps1.
param(
  [Parameter(Mandatory)][string]$Name,
  [string]$Seeds = "1,2",
  [Parameter(Mandatory)][string]$PromptFile,
  [string]$Ref = "",
  [int]$Size = 1024,
  [int]$Height = 0  # 0 = quadratisch
)
$ErrorActionPreference = 'Stop'
if (-not $Height) { $Height = $Size }
$sd = Join-Path $PSScriptRoot '..\.runtime\flux\sdcpp'
$m = Join-Path $sd 'models'
# Doppelte Anfuehrungszeichen wuerden beim Aufruf von sd-cli zerlegt.
$prompt = (Get-Content -Raw -Encoding UTF8 $PromptFile).Trim().Replace('"', "'")
New-Item -ItemType Directory -Force (Join-Path $sd 'out') | Out-Null
foreach ($seed in ($Seeds -split '[,\s]+' | Where-Object { $_ })) {
  $out = Join-Path $sd "out\${Name}_$seed.png"
  $a = @('--diffusion-model', "$m\flux-2-klein-4b-Q8_0.gguf", '--vae', "$m\flux2-vae.safetensors",
         '--llm', "$m\Qwen3-4B-Q8_0.gguf", '-p', $prompt, '--cfg-scale', '1.0', '--steps', '4',
         '--sampling-method', 'euler', '-W', $Size, '-H', $Height, '--seed', $seed, '--vae-tiling', '-o', $out)
  # Gezielt die erste Vulkan-Grafikkarte, nicht eine Onboard-Grafik; ueberschreibbar.
  $a += @('--backend', $(if ($env:MOOS_SD_BACKEND) { $env:MOOS_SD_BACKEND } else { 'vulkan0' }))
  if ($Ref) { $a += @('-r', $Ref) }
  Write-Host "Variante $seed ..."
  $watch = [Diagnostics.Stopwatch]::StartNew()
  & (Join-Path $sd 'bin\sd-cli.exe') @a
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) { Write-Host "sd-cli ist mit Fehler $LASTEXITCODE beendet."; exit 1 }
  [ordered]@{
    file = "${Name}_$seed.png"; prompt = $prompt; seed = [int]$seed; size = @($Size, $Height); steps = 4
    model = 'leejet/FLUX.2-klein-4B-GGUF (Q8_0), Qwen3-4B-Q8_0'; reference = $(if ($Ref) { Split-Path $Ref -Leaf } else { $null })
    runtime = 'stable-diffusion.cpp Vulkan'; generate_seconds = [int]$watch.Elapsed.TotalSeconds
  } | ConvertTo-Json | Set-Content -Encoding utf8 ([IO.Path]::ChangeExtension($out, '.json'))
}
