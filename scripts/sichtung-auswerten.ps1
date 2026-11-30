# Auswertung der Sichtungsliste (R78) als Funktion für scripts/freigabe-pruefen.ps1.
# Liest nur die übergebenen Zeilen: keine Dateien, kein Git, keine Unterprozesse.
# Wird per Punktaufruf eingebunden; Tests in tests/sichtung-auswerten.Tests.ps1.
#
# Die Spalten Tor und Ergebnis werden je Tabelle aus der Kopfzeile gelesen (erste
# Zelle "Nr", oder die Zeile nennt Tor und Ergebnis), nicht aus einer festen Position: Von Hand vorbereitete Listen haben
# andere Spalten (v1.39: "Stelle" statt "Breite", zusätzliche Spalten) und
# Hilfstabellen, deren Zeilen ebenfalls mit W01, P09 oder I03 beginnen. Regeln:
# - Tabelle mit Kopf "Nr ... Ergebnis" oder mit den Spalten Tor (nicht vorn) und Ergebnis: Jede Datenzeile zählt, gleich wie ihre Nummer
#   aussieht (v1.40 hat auch V01 bis V06). Ist ihr Tor nicht G3, G4 oder G5, steht
#   sie in TorUnbekannt und sperrt G8. Ganz leere Zeilen zählen nicht.
# - Zeile mit weniger Zellen als die Ergebnis-Spalte: unlesbar.
# - Alle anderen Tabellenzeilen werden übergangen (z. B. Seitenverweise, Übersicht je
#   Tor), außer eine Zelle ist eine Prüfnummer (Buchstaben und Ziffern wie W01) und
#   eine weitere beginnt mit G3, G4 oder G5 (dann unlesbar für dieses Tor) oder lautet
#   Nein (dann TorUnbekannt). Beides sperrt G8 (fail-closed). Grenze: Außerhalb einer
#   Ergebnis-Tabelle wird eine Zeile ohne Prüfnummer, oder ohne Tor und ohne Nein,
#   nicht erkannt.
# - Fettschrift (**) wird ignoriert; Tabellen ohne führende Pipe zählen mit.

function Split-Tabellenzeile([string]$Zeile) {
    $inhalt = $Zeile.Trim()
    if ($inhalt.StartsWith('|')) { $inhalt = $inhalt.Substring(1) }
    if ($inhalt.EndsWith('|') -and -not $inhalt.EndsWith('\|')) { $inhalt = $inhalt.Substring(0, $inhalt.Length - 1) }
    return @([regex]::Split($inhalt, '(?<!\\)\|') | ForEach-Object { $_.Trim() })
}

# Rückgabe: Tore (je G3, G4, G5 die Zähler Ja, Nein, Leer, Unlesbar und die Nummern)
# und TorUnbekannt (Nummern ohne erkanntes Tor).
function Get-SichtungAuswertung([string[]]$Zeilen) {
    $sichtung = @{}
    foreach ($tor in @("G3", "G4", "G5")) { $sichtung[$tor] = [ordered]@{ Ja = 0; Nein = 0; Leer = 0; Unlesbar = 0; NeinNr = @(); UnlesbarNr = @() } }
    $spalten = $null
    $torUnbekannt = @()
    $zeilenNr = 0
    foreach ($zeile in $Zeilen) {
        $zeilenNr++
        if ($zeile -notmatch '(?<!\\)\|') { $spalten = $null; continue }
        if ($zeile -match '^[\s:|-]+$') { continue }
        $zellen = @(Split-Tabellenzeile $zeile | ForEach-Object { ($_ -replace '\*', '').Trim() })
        # Ohne "Nr" ist es nur dann ein Kopf, wenn Tor nicht vorn steht (sonst Übersicht
        # je Tor) und keine Zelle ein Tor nennt (sonst Datenzeile).
        $kopfOhneNr = $zellen[0] -ne 'Tor' -and $zellen -match '^Tor$' -and $zellen -match '^Ergebnis' -and -not ($zellen -match '^G[1-8]$')
        if ($zellen[0] -match '^Nr\.?$' -or $kopfOhneNr) {
            $torIndex = [array]::FindIndex([string[]]$zellen, [Predicate[string]] { param($z) $z -match '^Tor$' })
            $ergebnisIndex = [array]::FindIndex([string[]]$zellen, [Predicate[string]] { param($z) $z -match '^Ergebnis' })
            $spalten = if ($ergebnisIndex -ge 0) { @{ Tor = $torIndex; Ergebnis = $ergebnisIndex } } else { $null }
            continue
        }
        if (-not ($zellen | Where-Object { $_ })) { continue }
        # Nummer für die Meldung: erste Zelle, im Zitatblock die zweite, sonst die Zeile.
        $nr = @($zellen | Where-Object { $_ -ne '>' })[0] -replace '^>\s*', ''
        if (-not $zellen[0]) { $nr = "Zeile $zeilenNr" }
        if ($null -eq $spalten) {
            if (-not ($zellen | Where-Object { $_ -match '^(>\s*)?(?!G[1-8]$)[A-Za-z]{1,2}-?\d+[a-z]?$' })) { continue }
            $genannt = $zellen | Where-Object { $_ -match '^G[345]\b' } | Select-Object -First 1
            if ($genannt) {
                $tor = $genannt.Substring(0, 2).ToUpperInvariant()
                $sichtung[$tor].Unlesbar++; $sichtung[$tor].UnlesbarNr += $nr
            } elseif ($zellen | Where-Object { $_ -match '^(?i)nein$' }) {
                $torUnbekannt += $nr
            }
            continue
        }
        $tor = if ($spalten.Tor -ge 0 -and $zellen.Count -gt $spalten.Tor) { $zellen[$spalten.Tor] } else { "" }
        if (-not $sichtung.ContainsKey($tor)) { $torUnbekannt += $nr; continue }
        if ($zellen.Count -le $spalten.Ergebnis) { $sichtung[$tor].Unlesbar++; $sichtung[$tor].UnlesbarNr += $nr; continue }
        $wert = $zellen[$spalten.Ergebnis]
        if ($wert -match '^(?i)ja$') { $sichtung[$tor].Ja++ }
        elseif ($wert -match '^(?i)nein$') { $sichtung[$tor].Nein++; $sichtung[$tor].NeinNr += $nr }
        else { $sichtung[$tor].Leer++ }
    }
    return [pscustomobject]@{ Tore = $sichtung; TorUnbekannt = @($torUnbekannt) }
}
