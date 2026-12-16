# Arbeitet tools/bildplan.tsv ab: je Zeile Name, Vorbild (- = keins,
# haus = Waldhaeuschen), Seeds, Prompt. {STIL} im Prompt wird durch den
# gemeinsamen Stilblock ersetzt. Fertige Bilder werden uebersprungen, ein
# Abbruch kann also jederzeit fortgesetzt werden.
$ErrorActionPreference = 'Stop'
$sd = Join-Path $PSScriptRoot '..\.runtime\flux\sdcpp'
$stil = 'Same art style as a detailed enchanted fairy-tale cottage illustration: highly detailed stylized 3D painted look, realistic organic materials, soft golden sunlight from the upper left, rich ambient occlusion, handcrafted miniature diorama. Elevated three-quarter view about 30 degrees from above. Centered and fully visible with generous margin on all sides, isolated on a plain flat very dark background, no text, no logos.'
# {HELL}: weiches Tageslicht und Grassockel (freundliche Haeuser, ab Dezember 2026).
$hell = 'Hand-painted fairy-tale village building game illustration with rich natural materials: visible wood grain, individually painted weathered shingles, soft plaster texture, a little moss and climbing plants, charming crooked handcrafted shapes, not plastic, not a toy. Soft even overcast summer daylight: gentle soft shading, no spotlight, no light beam, no glowing yellow light patches, no harsh contrast, no black shadows, friendly natural slightly muted colours. The building stands on a low round meadow mound of natural medium-green grass with painted grass blades, a few wildflowers and a few small stones at the rim, no rocky cliff. Elevated three-quarter view about 30 degrees from above. Centered and fully visible with generous margin on all sides, isolated on a plain flat medium grey background, no text, no logos, no characters.'
$lines = Get-Content -Encoding UTF8 (Join-Path $PSScriptRoot 'bildplan.tsv') | Where-Object { $_ -and -not $_.StartsWith('#') }
$i = 0
foreach ($line in $lines) {
  $i++
  $name, $ref, $seeds, $prompt = $line -split "`t", 4
  $todo = @($seeds -split ',' | Where-Object { -not (Test-Path (Join-Path $sd "out\${name}_$_.png")) })
  if (-not $todo) { continue }
  $file = Join-Path $sd "prompts\$name.txt"
  Set-Content -Encoding UTF8 $file $prompt.Replace('{STIL}', $stil).Replace('{HELL}', $hell)
  $refPath = switch ($ref) { '-' { '' } 'haus' { Join-Path $sd 'refs\vorbild_waldhaus.png' } default { Join-Path $sd "refs\$ref" } }
  Write-Host "[$i/$($lines.Count)] $name ($($todo -join ','))  $(Get-Date -Format HH:mm)"
  $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'bild_sdcpp.ps1'), '-Name', $name, '-Seeds', ($todo -join ','), '-PromptFile', $file)
  # Buehnen der Minispiele im Breitbild.
  if ($name.StartsWith('Szene_')) { $a += @('-Size', '1344', '-Height', '768') }
  if ($refPath) { $a += @('-Ref', $refPath) }
  # Eigener Prozess: ein Fehler bei einem Bild beendet nicht die ganze Serie.
  # Statusmeldungen auf dem Fehlerkanal sind keine Fehler: nur den Exit-Code werten.
  $ErrorActionPreference = 'Continue'
  & powershell @a *> (Join-Path $sd "out\log_$name.txt")
  if ($LASTEXITCODE -ne 0) { Write-Host "  Fehler, siehe out\log_$name.txt" }
}
Write-Host "Fertig $(Get-Date -Format HH:mm)"
