# Pester-Tests für scripts/sichtung-auswerten.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests/sichtung-auswerten.Tests.ps1
# Die Funktion wird direkt aufgerufen: kein Mini-Projekt, kein Git, keine Unterprozesse.

Describe "Get-SichtungAuswertung" {
    BeforeAll {
        . (Join-Path (Split-Path -Parent $PSScriptRoot) "scripts/sichtung-auswerten.ps1")

        # Kurzform je Tor: "Ja/Nein/Leer/Unlesbar".
        function Get-Zahlen($Auswertung, [string]$Tor) {
            $s = $Auswertung.Tore[$Tor]
            return "$($s.Ja)/$($s.Nein)/$($s.Leer)/$($s.Unlesbar)"
        }
        function Assert-Gleich($Ist, $Soll, [string]$Was) {
            if ("$Ist" -cne "$Soll") { throw "${Was}: erwartet '$Soll', erhalten '$Ist'" }
        }

        $script:Kopf = @("| Nr | Tor | Bereich | Ergebnis (Ja/Nein) | Bemerkung |", "|---|---|---|---|---|")
    }

    It "zählt Ja, Nein und leer je Tor" {
        $a = Get-SichtungAuswertung ($script:Kopf + @("| W01 | G4 | x | Ja | |", "| W02 | G4 | x | Nein | |", "| W03 | G4 | x |  | |", "| P01 | G3 | x | Ja | |"))
        Assert-Gleich (Get-Zahlen $a "G4") "1/1/1/0" "G4"
        Assert-Gleich (Get-Zahlen $a "G3") "1/0/0/0" "G3"
        Assert-Gleich (Get-Zahlen $a "G5") "0/0/0/0" "G5"
        Assert-Gleich ($a.Tore["G4"].NeinNr -join ",") "W02" "NeinNr"
        Assert-Gleich $a.TorUnbekannt.Count 0 "TorUnbekannt"
    }

    It "liest Spalten aus der Kopfzeile, auch mit zusätzlicher Spalte" {
        $a = Get-SichtungAuswertung @("| Nr | Tor | Bereich | Adresse | Ergebnis |", "|---|---|---|---|---|", "| W01 | G4 | x | /a | Nein |")
        Assert-Gleich (Get-Zahlen $a "G4") "0/1/0/0" "G4"
    }

    It "zählt fett gesetzte Nummer, Tor, Ergebnis und Spaltenkopf (S1)" {
        $a = Get-SichtungAuswertung @("| **Nr** | **Tor** | **Ergebnis** |", "|---|---|---|", "| **W02** | **G4** | **Nein** |")
        Assert-Gleich (Get-Zahlen $a "G4") "0/1/0/0" "G4"
    }

    It "zählt Nummern ab drei Stellen (S1)" {
        $a = Get-SichtungAuswertung ($script:Kopf + "| W100 | G4 | x | Nein | |")
        Assert-Gleich ($a.Tore["G4"].NeinNr -join ",") "W100" "NeinNr"
    }

    It "zählt Tabellen ohne führende Pipe (S1)" {
        $a = Get-SichtungAuswertung @("Nr | Tor | Ergebnis", "---|---|---", "W02 | G4 | Nein")
        Assert-Gleich (Get-Zahlen $a "G4") "0/1/0/0" "G4"
    }

    It "meldet Punkte ohne erkanntes Tor bei anderer Kopfzeile oder anderem Wert (S1)" {
        $a = Get-SichtungAuswertung @(
            "| Nr | Freigabetor | Ergebnis |", "|---|---|---|", "| W02 | G4 | Nein |", "",
            "| Nr | Tor | Ergebnis |", "|---|---|---|", "| W03 | G4 UI | Nein |")
        Assert-Gleich ($a.TorUnbekannt -join ",") "W02,W03" "TorUnbekannt"
    }

    It "meldet unlesbar, wenn die Ergebnis-Spalte oder die Ergebniszelle fehlt" {
        $a = Get-SichtungAuswertung @("| Nr | Tor | Prüfpunkt |", "|---|---|---|", "| W02 | G4 | x |", "",
            "| Nr | Tor | Bereich | Ergebnis |", "|---|---|---|---|", "| P01 | G3 |")
        Assert-Gleich (Get-Zahlen $a "G4") "0/0/0/1" "G4"
        Assert-Gleich (Get-Zahlen $a "G3") "0/0/0/1" "G3"
    }

    It "findet das Tor ohne Kopfzeile auch außerhalb der zweiten Spalte (S1)" {
        $a = Get-SichtungAuswertung @("| Nummer | Bereich | **Tor** |", "|---|---|---|", "| W02 | x | **G4** |")
        Assert-Gleich ($a.Tore["G4"].UnlesbarNr -join ",") "W02" "UnlesbarNr"
    }

    It "übergeht Hilfstabellen und Fließtext mit senkrechtem Strich" {
        $a = Get-SichtungAuswertung @("| Punkt | Stelle | Seite |", "|---|---|---|", "| P09 | Personenliste | 4 |", "", "Hinweis: Breite | Höhe frei.")
        foreach ($tor in @("G3", "G4", "G5")) { Assert-Gleich (Get-Zahlen $a $tor) "0/0/0/0" $tor }
        Assert-Gleich $a.TorUnbekannt.Count 0 "TorUnbekannt"
    }

    It "trennt Zellen nicht an maskierten Strichen" {
        $a = Get-SichtungAuswertung ($script:Kopf + "| W01 | G4 | a \| b | Nein | |")
        Assert-Gleich (Get-Zahlen $a "G4") "0/1/0/0" "G4"
    }

    It "nimmt eine leere Liste an" {
        $a = Get-SichtungAuswertung @()
        Assert-Gleich (Get-Zahlen $a "G4") "0/0/0/0" "G4"
    }
}
