# Auswertung der Sichtungsliste (R78) als Funktion für scripts/freigabe-pruefen.ps1.
# Liest nur die übergebenen Zeilen: keine Dateien, kein Git, keine Unterprozesse.
# Wird per Punktaufruf eingebunden; Tests in tests/sichtung-auswerten.Tests.ps1.
#
# Die Spalten Tor und Ergebnis werden je Tabelle aus der Kopfzeile gelesen (erste
# Zelle "Nr"), nicht aus einer festen Position: Von Hand vorbereitete Listen haben
# andere Spalten (v1.39: "Stelle" statt "Breite", zusätzliche Spalten) und
# Hilfstabellen, deren Zeilen ebenfalls mit W01, P09 oder I03 beginnen. Regeln:
# - Tabelle mit Kopf "Nr ... Ergebnis": Zeilen mit Nummer werden gezählt.
# - Tabelle ohne Ergebnis-Spalte (z. B. Seitenverweise): Zeilen werden übergangen,
#   es sei denn, eine Zelle nennt genau ein Tor G3 bis G5. Dann zählt die Zeile als
#   unlesbar und sperrt G8 wie ein leerer Punkt (fail-closed).
# - Zeile mit weniger Zellen als die Ergebnis-Spalte: unlesbar.
# - Nacharbeit S1: Eine Zeile mit Nummer in einer Tabelle mit Ergebnis-Spalte, deren
#   Tor nicht G3, G4 oder G5 ist, steht in TorUnbekannt und sperrt G8. Fettschrift
#   (**) wird in Kopf, Nummer, Tor und Ergebnis ignoriert, Nummern haben mindestens
#   zwei Stellen, und Tabellen ohne führende Pipe zählen mit.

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
    foreach ($zeile in $Zeilen) {
        if ($zeile -notmatch '(?<!\\)\|') { $spalten = $null; continue }
        if ($zeile -match '^[\s:|-]+$') { continue }
        $zellen = @(Split-Tabellenzeile $zeile | ForEach-Object { ($_ -replace '\*', '').Trim() })
        if ($zellen[0] -match '^Nr\.?$') {
            $torIndex = [array]::FindIndex([string[]]$zellen, [Predicate[string]] { param($z) $z -match '^Tor$' })
            $ergebnisIndex = [array]::FindIndex([string[]]$zellen, [Predicate[string]] { param($z) $z -match '^Ergebnis' })
            $spalten = if ($ergebnisIndex -ge 0) { @{ Tor = $torIndex; Ergebnis = $ergebnisIndex } } else { $null }
            continue
        }
        if ($zellen[0] -notmatch '^[WPI]\d{2,}$') { continue }
        $nr = $zellen[0]
        if ($null -eq $spalten) {
            $genannt = $zellen | Where-Object { $sichtung.ContainsKey($_) } | Select-Object -First 1
            if ($genannt) { $sichtung[$genannt].Unlesbar++; $sichtung[$genannt].UnlesbarNr += $nr }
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
