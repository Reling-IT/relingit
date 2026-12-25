<#
Zweck:
    Prüft nur lesend, ob ein Pull Request noch genau dem freigegebenen Head
    entspricht und zusammengeführt werden könnte (Auftrag R79). Das Skript
    führt nichts zusammen, ändert nichts und zeigt keine Freigabe an: Es weiß
    nicht, ob der Product Owner den angegebenen Head freigegeben hat.

Eingabe:
    -PullRequest  Nummer des Pull Requests.
    -Head         Freigegebener Head-SHA, vollständig mit 40 Zeichen.
    -Repo         Repository (Standard: Reling-IT/relingit).

Voraussetzung: PowerShell 7, gh (GitHub CLI) angemeldet.

Prüfungen (Regeln: CLAUDE.md, Abschnitt „Maßgebliche Regeln“):
    Head                 Aktueller Head gleich freigegebenem Head. Jeder andere
                         Head braucht eine neue Freigabe, auch nach einem
                         Nachziehen des Zielzweigs.
    Änderungszeilen      Nur bei geändertem Head: Vergleich der geänderten Zeilen
                         beider Stände gegen den Zielzweig. Nur Information.
    CI                   Check-Runs und Commit-Status genau am aktuellen Head.
                         Jede Pflichtprüfung muss erfolgreich sein.
    Zusammenführbarkeit  Offen, kein Entwurf, von GitHub als konfliktfrei und
                         nicht blockiert gemeldet.

Alle Daten kommen über `gh api --method GET`. Git wird nicht aufgerufen, ein
git fetch ist nicht nötig.

Exit 0: alles passt. Exit 1: mindestens eine Prüfung passt nicht oder ist unklar.
Exit 2: Abbruch ohne Ergebnis (ungültige Eingabe, gh fehlt, Netz- oder Rechtefehler).
#>
param(
    # Beide als Text, damit falsche Eingaben mit klarer Meldung und Exit 2 enden.
    [string]$PullRequest = "",
    [string]$Head = "",
    [string]$Repo = "Reling-IT/relingit"
)

$ErrorActionPreference = "Stop"

function Stop-OhneErgebnis([string]$Grund) {
    Write-Output "Abbruch ohne Ergebnis: $Grund"
    exit 2
}

# Texte von GitHub (Titel, Namen): Steuerzeichen und Tabellenstriche entschärfen.
function Get-Klartext([string]$Text) {
    return (($Text -replace '\p{C}', ' ') -replace '\|', '/').Trim()
}

# Einziger Zugang zu GitHub: immer GET. Mit -Seiten werden alle Seiten geholt
# (Ergebnis ist dann eine Liste von Seiten). Wirft bei jedem Fehler.
function Get-GitHub([string]$Pfad, [switch]$Seiten) {
    $argumente = @("api", "--method", "GET")
    if ($Seiten) { $argumente += @("--paginate", "--slurp") }
    $argumente += "repos/$Repo/$Pfad"
    $kodierung = [Console]::OutputEncoding
    $ErrorActionPreference = "Continue"
    try {
        [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
        $alles = @(& gh @argumente 2>&1)
        $code = $LASTEXITCODE
    } finally {
        [Console]::OutputEncoding = $kodierung
        $ErrorActionPreference = "Stop"
    }
    $fehler = Get-Klartext (@($alles | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }) -join " ")
    if ($code -ne 0) {
        $art = if ($fehler -match 'rate limit') { "Abfragegrenze von GitHub erreicht" }
            elseif ($fehler -match 'HTTP 40[13]') { "Rechte oder Anmeldung reichen nicht" }
            elseif ($fehler -match 'HTTP 404') { "nicht gefunden oder kein Zugriff" }
            else { "Netz- oder Abfragefehler" }
        throw "$art bei $Pfad (gh Exit $code): $fehler"
    }
    $text = @($alles | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] }) -join "`n"
    try { $daten = ConvertFrom-Json -InputObject $text -NoEnumerate } catch { $daten = $null }
    if ($null -eq $daten) { throw "Antwort ohne gültiges JSON bei $Pfad" }
    return , $daten
}

function Get-PullRequest {
    $pr = Get-GitHub "pulls/$PullRequest"
    if ("$($pr.head.sha)" -cnotmatch '^[0-9a-f]{40}\z' -or -not $pr.base.ref) { throw "Antwort zum Pull Request ohne Head oder Zielzweig" }
    return $pr
}

# Geänderte Zeilen eines Stands gegen den Zielzweig (Drei-Punkt-Vergleich), je Datei.
# Zeilennummern und Kontext bleiben außen vor, weil sie sich beim Nachziehen verschieben.
function Get-Aenderungen([string]$Basis, [string]$Sha) {
    $vergleich = Get-GitHub "compare/$Basis...$($Sha)?per_page=1"
    if ($null -eq $vergleich.files) { throw "Vergleich ohne Dateiliste" }
    # GitHub liefert höchstens 300 Dateien; ab da ist die Liste vielleicht unvollständig.
    if (@($vergleich.files).Count -ge 300) { throw "300 oder mehr Dateien, Liste möglicherweise unvollständig" }
    $dateien = [System.Collections.Generic.SortedDictionary[string, object]]::new([System.StringComparer]::Ordinal)
    foreach ($datei in $vergleich.files) {
        $zeilen = $null
        if ($datei.patch) { $zeilen = @("$($datei.patch)".Split("`n") | Where-Object { $_ -match '^[+\-\\]' }) -join "`n" }
        $dateien["$($datei.filename)"] = [pscustomobject]@{ Art = "$($datei.status) $($datei.previous_filename)"; Zeilen = $zeilen; Blob = "$($datei.sha)" }
    }
    return , $dateien
}

function Compare-Aenderungen([string]$Basis, [string]$Alt, [string]$Neu) {
    $a = Get-Aenderungen $Basis $Alt
    $b = Get-Aenderungen $Basis $Neu
    $verschieden = @(); $unklar = @()
    foreach ($name in @(@($a.Keys) + @($b.Keys) | Sort-Object -Unique -CaseSensitive)) {
        if (-not $a.ContainsKey($name) -or -not $b.ContainsKey($name) -or $a[$name].Art -cne $b[$name].Art) { $verschieden += $name; continue }
        # Ohne Zeilen (Binärdatei oder sehr große Datei) zählt nur der gleiche Dateiinhalt.
        if ($null -eq $a[$name].Zeilen -or $null -eq $b[$name].Zeilen) {
            if (-not $a[$name].Blob -or $a[$name].Blob -cne $b[$name].Blob) { $unklar += $name }
        } elseif ($a[$name].Zeilen -cne $b[$name].Zeilen) { $verschieden += $name }
    }
    function Get-Liste([string[]]$Namen) {
        $text = Get-Klartext (@($Namen | Select-Object -First 5) -join ", ")
        if ($Namen.Count -gt 5) { $text += " und $($Namen.Count - 5) weitere" }
        return $text
    }
    if ($verschieden.Count) { return "verschieden: $(Get-Liste $verschieden)" }
    if ($unklar.Count) { return "nicht vergleichbar (ohne Zeilen, Inhalt anders): $(Get-Liste $unklar)" }
    return "gleich ($($b.Count) Dateien)"
}

# Pflichtprüfungen des Zielzweigs aus Branchschutz und Regelsätzen.
function Get-Pflichtpruefungen($Zweig, $Regelseiten) {
    if ($Zweig.protected -isnot [bool] -or ($Zweig.protected -and $null -eq $Zweig.protection)) { throw "Branchschutz des Zielzweigs nicht lesbar" }
    foreach ($c in $Zweig.protection.required_status_checks.checks) { if ($c) { [pscustomobject]@{ Name = "$($c.context)"; App = $c.app_id } } }
    foreach ($seite in $Regelseiten) {
        foreach ($regel in $seite) {
            if ($regel.type -ne "required_status_checks") { continue }
            foreach ($c in $regel.parameters.required_status_checks) { [pscustomobject]@{ Name = "$($c.context)"; App = $c.integration_id } }
        }
    }
}

# Liefert Urteil und Einzelheiten zur CI am Head $Sha.
function Get-CiUrteil([string]$Sha, $Pflicht, $CheckSeiten, $StatusSeiten) {
    $pruefungen = @(); $maengel = @(); $hinweise = @()
    $gemeldet = 0; $gelesen = 0
    foreach ($seite in $CheckSeiten) {
        if ($null -eq $seite.total_count) { throw "Antwort zu den Check-Runs unvollständig" }
        $gemeldet = [Math]::Max($gemeldet, [int]$seite.total_count)
        foreach ($c in $seite.check_runs) {
            $gelesen++
            $stand = if ("$($c.head_sha)" -cne $Sha) { "gehört zu einem anderen Head" }
                elseif ($c.status -ne "completed") { "noch nicht fertig ($($c.status))" }
                else { "$($c.conclusion)" }
            $pruefungen += [pscustomobject]@{ Name = "$($c.name)"; App = $c.app.id; Stand = $stand }
        }
    }
    if ($gelesen -ne $gemeldet) { $maengel += "nur $gelesen von $gemeldet Check-Runs gelesen" }
    $gemeldet = 0; $gelesen = 0
    foreach ($seite in $StatusSeiten) {
        if ($null -eq $seite.total_count -or "$($seite.sha)" -cne $Sha) { throw "Antwort zum Commit-Status unvollständig oder zu einem anderen Head" }
        $gemeldet = [Math]::Max($gemeldet, [int]$seite.total_count)
        foreach ($s in $seite.statuses) {
            $gelesen++
            $stand = if ($s.state -eq "pending") { "noch nicht fertig (pending)" } else { "$($s.state)" }
            $pruefungen += [pscustomobject]@{ Name = "$($s.context)"; App = $null; Stand = $stand }
        }
    }
    if ($gelesen -ne $gemeldet) { $maengel += "nur $gelesen von $gemeldet Commit-Status gelesen" }

    # Jede Prüfung zählt, auch ein älterer abgebrochener Lauf am selben Head.
    foreach ($p in $pruefungen) {
        if ($p.Stand -eq "success") { continue }
        $text = "$(Get-Klartext $p.Name): $(if ($p.Stand) { Get-Klartext $p.Stand } else { 'ohne Ergebnis' })"
        $istPflicht = @($Pflicht | Where-Object { $_.Name -ceq $p.Name }).Count -gt 0
        if ($p.Stand -in @("skipped", "neutral") -and -not $istPflicht) { $hinweise += "$text, keine Pflichtprüfung" } else { $maengel += $text }
    }
    # App-Bindung: Ist eine App vorgeschrieben, zählt nur deren Check-Run (-1 und leer = jede).
    foreach ($q in $Pflicht) {
        $treffer = @($pruefungen | Where-Object { $_.Name -ceq $q.Name -and ($null -eq $q.App -or $q.App -eq -1 -or $_.App -eq $q.App) })
        if ($treffer.Count -eq 0) { $maengel += "Pflichtprüfung fehlt: $(Get-Klartext $q.Name)" }
    }
    $erfolgreich = @($pruefungen | Where-Object { $_.Stand -eq "success" }).Count
    if ($pruefungen.Count -eq 0) { $maengel += "keine Prüfungen vorhanden" }
    elseif ($erfolgreich -eq 0 -and $maengel.Count -eq 0) { $maengel += "keine erfolgreiche Prüfung" }
    if (@($Pflicht).Count -eq 0) { $hinweise += "für den Zielzweig ist keine Pflichtprüfung hinterlegt" }

    $text = "$erfolgreich von $($pruefungen.Count) erfolgreich an $Sha"
    if ($maengel.Count + $hinweise.Count) { $text += "; " + (@($maengel + $hinweise) -join "; ") }
    return [pscustomobject]@{ Passt = ($maengel.Count -eq 0); Text = $text }
}

function Get-Zusammenfuehrbarkeit($Pr) {
    if ($Pr.merged -eq $true) { return @("passt nicht", "bereits zusammengeführt") }
    if ($Pr.state -ne "open") { return @("passt nicht", "Pull Request ist nicht offen ($(Get-Klartext $Pr.state))") }
    if ($Pr.draft -isnot [bool]) { return @("unklar", "Entwurfsstatus nicht lesbar") }
    if ($Pr.draft) { return @("passt nicht", "Pull Request ist ein Entwurf") }
    if ($Pr.mergeable -isnot [bool] -or -not $Pr.mergeable_state -or $Pr.mergeable_state -eq "unknown") {
        return @("unklar", "GitHub hat die Zusammenführbarkeit noch nicht berechnet (UNKNOWN); in einigen Sekunden erneut prüfen")
    }
    if (-not $Pr.mergeable) { return @("passt nicht", "Konflikt mit dem Zielzweig ($(Get-Klartext $Pr.mergeable_state))") }
    switch ($Pr.mergeable_state) {
        "clean" { return @("passt", "offen, kein Entwurf, konfliktfrei (clean)") }
        "has_hooks" { return @("passt", "offen, kein Entwurf, konfliktfrei (has_hooks)") }
        "behind" { return @("passt nicht", "Zweig liegt hinter dem Zielzweig (behind); Nachziehen ändert den Head und braucht eine neue Freigabe") }
        "blocked" { return @("passt nicht", "durch den Branchschutz blockiert (blocked)") }
        "unstable" { return @("passt nicht", "eine Prüfung ist nicht erfolgreich (unstable)") }
    }
    return @("unklar", "unbekannter Zustand: $(Get-Klartext $Pr.mergeable_state)")
}

# --- Eingaben prüfen ----------------------------------------------------------

$aufruf = "Aufruf: ./scripts/merge-pruefen.ps1 -PullRequest <Nummer> -Head <vollständiger Head-SHA>"
if ($PullRequest -notmatch '^[1-9][0-9]{0,8}\z') { Stop-OhneErgebnis "Nummer des Pull Requests fehlt oder ist ungültig. $aufruf" }
if ($Head -notmatch '^[0-9a-fA-F]{40}\z') { Stop-OhneErgebnis "Der freigegebene Head muss der vollständige SHA mit 40 Zeichen (0-9, a-f) sein, keine Kurzform. $aufruf" }
if ($Repo -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_][A-Za-z0-9._-]*\z') { Stop-OhneErgebnis "Repository in der Form Besitzer/Name angeben." }
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Stop-OhneErgebnis "gh (GitHub CLI) nicht gefunden." }
$Head = $Head.ToLowerInvariant()

# --- Lesen und auswerten ------------------------------------------------------

$zeilen = @()
try {
    $pr = Get-PullRequest
    $aktuell = $pr.head.sha
    $zielzweig = [uri]::EscapeDataString($pr.base.ref)
    $zweig = Get-GitHub "branches/$zielzweig"
    $pflicht = @(Get-Pflichtpruefungen $zweig (Get-GitHub "rules/branches/$($zielzweig)?per_page=100" -Seiten))
    $ci = Get-CiUrteil $aktuell $pflicht (Get-GitHub "commits/$aktuell/check-runs?per_page=100" -Seiten) (Get-GitHub "commits/$aktuell/status?per_page=100" -Seiten)

    if ($aktuell -ceq $Head) {
        $zeilen += , @("Head", "passt", "unverändert $aktuell")
        $zeilen += , @("Änderungszeilen", "passt", "gleicher Head, daher gleich ($($pr.changed_files) Dateien, +$($pr.additions) -$($pr.deletions))")
    } else {
        $zeilen += , @("Head", "passt nicht", "freigegeben $Head, aktuell $aktuell; die Freigabe gilt nicht für den aktuellen Head, neue Freigabe nötig")
        $vergleich = if ($pr.state -ne "open") { "nicht verglichen, Pull Request ist nicht offen" }
            else { try { Compare-Aenderungen $zweig.commit.sha $Head $aktuell } catch { "nicht vergleichbar: $($_.Exception.Message)" } }
        $zeilen += , @("Änderungszeilen", "nur Information", "$vergleich; ersetzt keine Freigabe")
    }
    $zeilen += , @("CI", $(if ($ci.Passt) { "passt" } else { "passt nicht" }), $ci.Text)

    # Zweites Lesen: erkennt einen Push während der Prüfung. GitHub berechnet die
    # Zusammenführbarkeit erst nach der ersten Abfrage, deshalb zählt diese Antwort.
    $pr = Get-PullRequest
} catch {
    Stop-OhneErgebnis $_.Exception.Message
}
if ($pr.head.sha -cne $aktuell -or [uri]::EscapeDataString($pr.base.ref) -cne $zielzweig) {
    Stop-OhneErgebnis "Head oder Zielzweig hat sich während der Prüfung geändert; bitte erneut prüfen."
}
$zeilen += , (@("Zusammenführbarkeit") + (Get-Zusammenfuehrbarkeit $pr))

# --- Ausgabe ------------------------------------------------------------------

Write-Output "Merge-Prüfung (nur lesend): $Repo, Pull Request $PullRequest, Ziel $(Get-Klartext $pr.base.ref)"
Write-Output "$(Get-Klartext $pr.title) (https://github.com/$Repo/pull/$PullRequest)"
Write-Output ""
Write-Output "| Prüfung | Ergebnis | Einzelheiten |"
Write-Output "|---|---|---|"
foreach ($z in $zeilen) { Write-Output "| $($z -join ' | ') |" }
Write-Output ""

if (@($zeilen | Where-Object { $_[1] -ne "passt" }).Count -gt 0) {
    Write-Output "Ergebnis: passt nicht. Nicht zusammenführen."
    exit 1
}
Write-Output "Ergebnis: Alle Prüfungen passen. Das ist keine Freigabe; ob der Product Owner diesen Head freigegeben hat, prüft das Skript nicht."
Write-Output "Befehl, nur als Text und nicht ausgeführt. Nötig ist vorher die Freigabe des Product Owners für genau diesen Pull Request und Head:"
Write-Output "    gh pr merge $PullRequest -R $Repo --merge --match-head-commit $Head"
exit 0
