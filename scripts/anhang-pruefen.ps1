<#
Zweck:
    Prüft den Anhang gegen die Faktenliste docs/anhang-fakten.json (docs/ANHANG-PRUEFUNG.md).
    Dieselbe Prüfung läuft ohne -Standards in ci-check.ps1 bei jeder Version mit.

Eingabe:
    -Projekt    Projektordner (Standard: Ordner über scripts/).
    -Buch       Nur diese Buchfassung (HTML) prüfen, zum Beispiel vor der Übernahme nach
                source/. Die öffentlichen Seiten werden dann nicht geprüft.
    -Standards  Übersicht der Standards-Familie (data/standards.yaml aus der lokalen
                Arbeitskopie). Vergleicht die Faktenliste mit dieser Quelle.
    -Fakten     Andere Faktenliste (Standard: <Projekt>/docs/anhang-fakten.json).

Ausgabe:
    Hinweise (bekannte Abweichungen) und Fehler. Exit 0 ohne Fehler, sonst 1.
    Das Skript ändert nichts.
#>
param([string]$Projekt = "", [string]$Buch = "", [string]$Standards = "", [string]$Fakten = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "gemeinsam.ps1")
. (Join-Path $PSScriptRoot "anhang-auswerten.ps1")
if (-not $Projekt) { $Projekt = Split-Path -Parent $PSScriptRoot }
if (-not $Fakten) { $Fakten = Join-Path $Projekt "docs/anhang-fakten.json" }
$liste = Get-Content -Raw -Encoding utf8 -LiteralPath $Fakten | ConvertFrom-Json

$quelle = if ($Buch) { $Buch } else { Join-Path $Projekt "source/fahrt-zum-kunden.html" }
$html = Get-Content -Raw -Encoding utf8 -LiteralPath $quelle
$version = [regex]::Match($html, '<div\s+class="cover-meta">[\s\S]*?<span>\s*Version\s+(?<v>\d+\.\d+)\s*</span>').Groups['v'].Value
if (-not $version) { throw "Version im Deckblatt nicht lesbar: $quelle" }

if ($Buch) {
    $ort = Split-Path -Leaf $Buch
    $ergebnis = Split-AnhangBefunde (@(Test-AnhangAussagen $html $ort $liste) + @(Test-AnhangBuch $html $ort $liste $version)) $liste $version
} else {
    $ergebnis = Test-AnhangProjekt $Projekt $liste $version
}
$fehler = @($ergebnis.Fehler)
if ($Standards) {
    $fehler += @(Test-AnhangStandards (Get-Content -Raw -Encoding utf8 -LiteralPath $Standards) $liste | ForEach-Object { "$($_.Ort): [$($_.Pruefung)] $($_.Text)" })
} else {
    Write-Host "Hinweis: Ohne -Standards ist die Faktenliste nicht gegen die Standards-Repositories geprüft."
}
$ergebnis.Hinweise | ForEach-Object { Write-Host "Hinweis: $_" }
$fehler | ForEach-Object { Write-Host "FEHLER: $_" }
if ($fehler.Count -gt 0) { Write-Host "Ergebnis: v${version}, $($fehler.Count) Fehler, $(@($ergebnis.Hinweise).Count) bekannte Abweichung(en)."; exit 1 }
Write-Host "OK: Anhang v$version passt zur Faktenliste, $(@($ergebnis.Hinweise).Count) bekannte Abweichung(en)."
exit 0
