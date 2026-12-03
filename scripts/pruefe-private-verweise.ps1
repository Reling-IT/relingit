<#
.SYNOPSIS
  Meldet Verweise auf private Repositories in neuen Zeilen vor einem Commit auf ops/reports oder ops/queue.

.DESCRIPTION
  AGT-44 und Entscheidung des Product Owners vom 03.12.2026: Auf den öffentlichen Branches
  ops/reports und ops/queue stehen zu Arbeit in privaten Repositories nur Kurzverweise
  (bei Aufträgen Titel, Status, Abhängigkeit), keine Heads, Commits oder PR-Nummern.

  Geprüft werden die hinzugefügten Zeilen der vorgemerkten Änderungen (git diff --cached)
  oder, mit -Zeilen, die übergebenen Zeilen:
  - PR- und Commit-Verweise auf die privaten Repositories (Kurzform repo#Nummer und GitHub-Links).
  - Hexadezimale Kennungen (7 bis 40 Zeichen), die in einem lokalen Klon eines privaten
    Repositories einen Commit bezeichnen. Kennungen öffentlicher Commits werden nicht gemeldet.

  Nur lesen. Exit 0 ohne Befund, Exit 1 mit Befund. Kein Netzwerkzugriff.

.EXAMPLE
  pwsh scripts/pruefe-private-verweise.ps1 -Repo C:\dev\wt\relingit\rep
#>
[CmdletBinding()]
param(
    [string]$Repo = ".",
    [string[]]$PrivateKlone = @("C:\dev\relingit-intern", "C:\dev\relingit-agenten"),
    [string[]]$PrivateNamen = @("relingit-intern", "relingit-agenten"),
    [string[]]$Zeilen
)
$ErrorActionPreference = "Stop"

if ($null -eq $Zeilen) {
    $diff = & git -C $Repo diff --cached -U0 --no-color
    if ($LASTEXITCODE -ne 0) { throw "git diff --cached fehlgeschlagen in $Repo" }
    $datei = ""
    $Zeilen = foreach ($z in $diff) {
        if ($z -like "+++ b/*") { $datei = $z.Substring(6); continue }
        if ($z.StartsWith("+") -and -not $z.StartsWith("+++")) { "$datei`t$($z.Substring(1))" }
    }
}

$klone = @($PrivateKlone | Where-Object { Test-Path -LiteralPath (Join-Path $_ ".git") })
if ($klone.Count -lt $PrivateKlone.Count) {
    Write-Warning "Nicht alle privaten Klone gefunden; Commit-Kennungen werden nur gegen vorhandene geprüft: $($klone -join ', ')"
}
$namen = ($PrivateNamen | ForEach-Object { [regex]::Escape($_) }) -join "|"
$muster = @(
    "(?<![\w-])(?:$namen)\s*#\d+",
    "github\.com/[\w.-]+/(?:$namen)/(?:pull|commit|tree|blob)/"
)

$befunde = New-Object System.Collections.Generic.List[string]
$cache = @{}
foreach ($eintrag in $Zeilen) {
    foreach ($m in $muster) {
        foreach ($t in [regex]::Matches($eintrag, $m, "IgnoreCase")) { $befunde.Add("Verweis '$($t.Value)': $eintrag") }
    }
    foreach ($t in [regex]::Matches($eintrag, "(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])")) {
        $k = $t.Value
        if (-not $cache.ContainsKey($k)) {
            $cache[$k] = $null
            foreach ($klon in $klone) {
                & git -C $klon cat-file -e "$k^{commit}" 2>$null
                if ($LASTEXITCODE -eq 0) { $cache[$k] = Split-Path $klon -Leaf; break }
            }
        }
        if ($cache[$k]) { $befunde.Add("Commit '$k' aus $($cache[$k]): $eintrag") }
    }
}

if ($befunde.Count -eq 0) { "Keine Verweise auf private Repositories gefunden."; exit 0 }
"Verweise auf private Repositories ($($befunde.Count)), bitte durch einen Kurzverweis ersetzen:"
$befunde | ForEach-Object { "  $_" }
exit 1
