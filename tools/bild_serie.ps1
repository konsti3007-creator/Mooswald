# Arbeitet tools/bildplan.tsv ab: je Zeile Name, Vorbild (- = keins,
# haus = Waldhaeuschen), Seeds, Prompt. {STIL} im Prompt wird durch den
# gemeinsamen Stilblock ersetzt. Fertige Bilder werden uebersprungen, ein
# Abbruch kann also jederzeit fortgesetzt werden.
$ErrorActionPreference = 'Stop'
$sd = Join-Path $PSScriptRoot '..\.runtime\flux\sdcpp'
$stil = 'Same art style as a detailed enchanted fairy-tale cottage illustration: highly detailed stylized 3D painted look, realistic organic materials, soft golden sunlight from the upper left, rich ambient occlusion, handcrafted miniature diorama. Elevated three-quarter view about 30 degrees from above. Centered and fully visible with generous margin on all sides, isolated on a plain flat very dark background, no text, no logos.'
# {HELL}: weiches Tageslicht und Grassockel (freundliche Haeuser, ab Dezember 2026).
$hell = 'Hand-painted fairy-tale village building game illustration with rich natural materials: visible wood grain, individually painted weathered shingles, soft plaster texture, a little moss and climbing plants, charming crooked handcrafted shapes, not plastic, not a toy. Soft even overcast summer daylight: gentle soft shading, no spotlight, no light beam, no glowing yellow light patches, no harsh contrast, no black shadows, friendly natural slightly muted colours. The building stands on a low round meadow mound of natural medium-green grass with painted grass blades, a few wildflowers and a few small stones at the rim, no rocky cliff. Elevated three-quarter view about 30 degrees from above. Centered and fully visible with generous margin on all sides, isolated on a plain flat medium grey background, no text, no logos, no characters.'
# {KOPF}, {RUMPF}: fuenf Ansichten der besonderen Bewohner, dahinter steht das Kostuem.
$kopf = 'This picture is a game sprite sheet of one small forest elf: five separate heads in five viewing directions. Remove the acorn caps completely. Every one of the five heads wears exactly the same new hat and hair instead: {K} The first and second head look to the camera, the third head is a left profile, the fourth and the fifth head are seen from behind, there only the back of the hat, the hair and the ears are visible and no face. Keep exactly the same layout, the same five separate heads at the same positions and in the same size, the same elf ears, eyes and cheeks. Keep exactly the same handcrafted plastic 3D figure look and soft even light. Plain flat light blue background, no shadow, no text.'
$rumpf = 'This picture is a game sprite sheet of the clothes of one small doll: five separate empty costumes on an invisible mannequin, from left to right seen from the front, three-quarter front, exactly from the left side and therefore narrow, from behind at an angle, exactly from behind. Change the clothing in all five views into exactly the same new costume: {K} No leaf cloak any more. The short sleeves are empty: no body, no skin, no head, no neck, no arms, no hands, no legs. Keep exactly the same layout, the same five separate costumes at the same positions and in the same size. Keep exactly the same handcrafted plastic 3D figure look and soft even light. Plain flat light blue background, no shadow, no text.'
$lines = Get-Content -Encoding UTF8 (Join-Path $PSScriptRoot 'bildplan.tsv') | Where-Object { $_ -and -not $_.StartsWith('#') }
$i = 0
foreach ($line in $lines) {
  $i++
  $name, $ref, $seeds, $prompt = $line -split "`t", 4
  $todo = @($seeds -split ',' | Where-Object { -not (Test-Path (Join-Path $sd "out\${name}_$_.png")) })
  if (-not $todo) { continue }
  $file = Join-Path $sd "prompts\$name.txt"
  if ($prompt.StartsWith('{KOPF} ')) { $prompt = $kopf.Replace('{K}', $prompt.Substring(7)) }
  if ($prompt.StartsWith('{RUMPF} ')) { $prompt = $rumpf.Replace('{K}', $prompt.Substring(8)) }
  Set-Content -Encoding UTF8 $file $prompt.Replace('{STIL}', $stil).Replace('{HELL}', $hell)
  $refPath = switch ($ref) { '-' { '' } 'haus' { Join-Path $sd 'refs\vorbild_waldhaus.png' } default { Join-Path $sd "refs\$ref" } }
  Write-Host "[$i/$($lines.Count)] $name ($($todo -join ','))  $(Get-Date -Format HH:mm)"
  $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'bild_sdcpp.ps1'), '-Name', $name, '-Seeds', ($todo -join ','), '-PromptFile', $file)
  # Buehnen der Minispiele im Breitbild.
  if ($name.StartsWith('Szene_')) { $a += @('-Size', '1344', '-Height', '768') }
  if ($name.StartsWith('Reihe_')) { $a += @('-Size', '1344', '-Height', '384') }
  if ($refPath) { $a += @('-Ref', $refPath) }
  # Eigener Prozess: ein Fehler bei einem Bild beendet nicht die ganze Serie.
  # Statusmeldungen auf dem Fehlerkanal sind keine Fehler: nur den Exit-Code werten.
  $ErrorActionPreference = 'Continue'
  & powershell @a *> (Join-Path $sd "out\log_$name.txt")
  if ($LASTEXITCODE -ne 0) { Write-Host "  Fehler, siehe out\log_$name.txt" }
}
Write-Host "Fertig $(Get-Date -Format HH:mm)"
