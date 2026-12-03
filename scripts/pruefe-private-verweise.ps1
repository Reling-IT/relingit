<#
.SYNOPSIS
  Meldet Verweise auf private Repositories in neuen Zeilen vor einem Commit auf ops/reports oder ops/queue.

.DESCRIPTION
  AGT-44 und Entscheidung des Product Owners vom 03.12.2026: Auf den öffentlichen Branches
  ops/reports und ops/queue stehen zu Arbeit in privaten Repositories nur Kurzverweise
  (bei Aufträgen Titel, Status, Abhängigkeit), keine Heads, Commits oder PR-Nummern.

  Geprüft werden die hinzugefügten Zeilen der vorgemerkten Änderungen (git diff --cached)
  oder, mit -Zeilen, die übergebenen Zeilen:
  - Verweise auf die privaten Repositories mit PR-Nummer (Kurzform "repo#5", "repo PR #5")
    und Pfade wie "repo/pull/5", "repo/commit/…", "repo/issues/…" (mit oder ohne Host).
  - Hexadezimale Kennungen (7 bis 40 Zeichen, Groß- oder Kleinschreibung), die in einem
    lokalen Klon eines privaten Repositories einen Commit bezeichnen. Kennungen öffentlicher
    Commits werden nicht gemeldet.

  Grenzen: Ein Verweis ohne Repository-Namen ("Entwurfs-PR #1" im Satz über ein privates
  Repository) wird nicht erkannt. Commit-Kennungen werden nur gegen vorhandene lokale Klone
  geprüft; fehlen alle, endet das Skript mit Exit 2, außer mit -OhneKlone.

  Nur lesen, kein Netzwerkzugriff.
  Exit 0: kein Befund. Exit 1: Befund. Exit 2: Fehler (git, Repository, fehlende Klone).

.EXAMPLE
  pwsh scripts/pruefe-private-verweise.ps1 -Repo C:\dev\wt\relingit\rep
#>
[CmdletBinding()]
param(
    [string]$Repo = ".",
    [string[]]$PrivateKlone = @("C:\dev\relingit-intern", "C:\dev\relingit-agenten"),
    [string[]]$PrivateNamen = @("relingit-intern", "relingit-agenten"),
    [string[]]$Zeilen,
    [switch]$OhneKlone
)

function Stop-MitFehler([string]$Text) {
    [Console]::Error.WriteLine("Fehler: $Text")
    exit 2
}

$klone = @($PrivateKlone | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ ".git")) })
if ($klone.Count -eq 0 -and -not $OhneKlone) {
    Stop-MitFehler "Kein lokaler Klon eines privaten Repositories gefunden ($($PrivateKlone -join ', ')). Commit-Kennungen wären ungeprüft; mit -OhneKlone nur die PR-Verweise prüfen."
}

if ($null -eq $Zeilen) {
    if (-not (Test-Path -LiteralPath $Repo)) { Stop-MitFehler "Repository nicht gefunden: $Repo" }
    # Git gibt Pfade und Inhalt als UTF-8 aus; für die Dauer des Aufrufs so lesen.
    $kodierung = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
        $diff = & git -C $Repo -c core.quotePath=false diff --cached -U0 --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ 2>$null
        $code = $LASTEXITCODE
    } finally {
        [Console]::OutputEncoding = $kodierung
    }
    if ($code -ne 0) { Stop-MitFehler "git diff --cached fehlgeschlagen in $Repo" }
    if (-not $diff) { "Keine vorgemerkten Änderungen; nichts geprüft."; exit 0 }
    $datei = ""
    $imHunk = $false
    $Zeilen = foreach ($z in $diff) {
        if ($z.StartsWith("diff --git ")) { $imHunk = $false; continue }
        if (-not $imHunk) {
            if ($z.StartsWith("+++ b/")) { $datei = $z.Substring(6).TrimEnd("`t") }
            elseif ($z.StartsWith("@@")) { $imHunk = $true }
            continue
        }
        if ($z.StartsWith("@@")) { continue }
        if ($z.StartsWith("+")) { "$($datei): $($z.Substring(1))" }
    }
}

$namen = ($PrivateNamen | ForEach-Object { [regex]::Escape($_) }) -join "|"
$muster = @(
    "(?<![\w-])(?:$namen)\s*(?:PR\s*)?#\d+",
    "(?<![\w-])(?:$namen)/(?:pull|pulls|issues|commit|commits|compare|tree|blob|actions)\b"
)

$befunde = New-Object System.Collections.Generic.List[string]
$cache = @{}
foreach ($eintrag in $Zeilen) {
    $gesehen = @{}
    foreach ($m in $muster) {
        foreach ($t in [regex]::Matches($eintrag, $m, "IgnoreCase")) {
            if (-not $gesehen.ContainsKey($t.Value)) { $gesehen[$t.Value] = 1; $befunde.Add("Verweis '$($t.Value)': $eintrag") }
        }
    }
    foreach ($t in [regex]::Matches($eintrag, "(?<![0-9A-Za-z])[0-9A-Fa-f]{7,40}(?![0-9A-Za-z])")) {
        $k = $t.Value.ToLowerInvariant()
        if ($k -notmatch "[a-f]" -or $gesehen.ContainsKey($k)) { continue }
        $gesehen[$k] = 1
        if (-not $cache.ContainsKey($k)) {
            $cache[$k] = $null
            foreach ($klon in $klone) {
                & git -C $klon cat-file -e "$k^{commit}" 2>$null
                if ($LASTEXITCODE -eq 0) { $cache[$k] = Split-Path $klon -Leaf; break }
            }
        }
        if ($cache[$k]) { $befunde.Add("Commit '$($t.Value)' aus $($cache[$k]): $eintrag") }
    }
}

$geprueft = if ($klone.Count -gt 0) { "Commit-Kennungen geprüft gegen: $(($klone | ForEach-Object { Split-Path $_ -Leaf }) -join ', ')" } else { "Commit-Kennungen NICHT geprüft (-OhneKlone)" }
if ($befunde.Count -eq 0) { "Keine Verweise auf private Repositories gefunden. $geprueft."; exit 0 }
"Verweise auf private Repositories ($($befunde.Count)), bitte durch einen Kurzverweis ersetzen:"
$befunde | ForEach-Object { "  $_" }
$geprueft
exit 1
