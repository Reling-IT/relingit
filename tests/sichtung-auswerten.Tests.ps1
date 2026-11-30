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

    It "wertet in Ergebnis-Tabellen jede Datenzeile, unabhängig von der Nummer (M1)" {
        $a = Get-SichtungAuswertung ($script:Kopf + @("| V01 | G5 | x | Nein | |", "| W02a | G4 | x | Nein | |", "| `W03` | G4 | x | Ja | |", "|  | G3 | x |  | |"))
        Assert-Gleich ($a.Tore["G5"].NeinNr -join ",") "V01" "G5 NeinNr"
        Assert-Gleich (Get-Zahlen $a "G4") "1/1/0/0" "G4"
        Assert-Gleich (Get-Zahlen $a "G3") "0/0/1/0" "G3"
        Assert-Gleich $a.TorUnbekannt.Count 0 "TorUnbekannt"
    }

    It "meldet eine Datenzeile ohne Nummer und ohne Tor mit ihrer Zeile und übergeht leere Zeilen (M1)" {
        $a = Get-SichtungAuswertung ($script:Kopf + @("|  |  |  |  |  |", "|  | S9 | x | Nein | |"))
        Assert-Gleich ($a.TorUnbekannt -join ",") "Zeile 4" "TorUnbekannt"
    }

    It "verliert außerhalb erkannter Tabellen keine Nein-Zeile und kein Tor mit Zusatz (Soll 2)" {
        $a = Get-SichtungAuswertung @("| Nummer | Tor | Stand |", "|---|---|---|", "| W01 | G4 UI | Nein |", "", "| W02 |  | **Nein** |", "", "> | W03 | G3 | Nein |", "", "| Nr | Tor | Status |", "|---|---|---|", "| X1 | G5 Inhalt | offen |")
        Assert-Gleich ($a.Tore["G4"].UnlesbarNr -join ",") "W01" "G4"
        Assert-Gleich ($a.Tore["G3"].UnlesbarNr -join ",") "W03" "G3"
        Assert-Gleich ($a.Tore["G5"].UnlesbarNr -join ",") "X1" "G5"
        Assert-Gleich ($a.TorUnbekannt -join ",") "W02" "TorUnbekannt"
    }

    It "übergeht Übersichtstabellen je Tor ohne Prüfnummer" {
        $a = Get-SichtungAuswertung @("| Tor | Stand | Beleg |", "|---|---|---|", "| G3 Layout | offen | Liste unten |", "| G4 UI | Nein | x |", "| **G5 Inhalt** | bestätigt | wie G3 |")
        foreach ($tor in @("G3", "G4", "G5")) { Assert-Gleich (Get-Zahlen $a $tor) "0/0/0/0" $tor }
        Assert-Gleich $a.TorUnbekannt.Count 0 "TorUnbekannt"
    }

    It "wertet jede Tabelle mit den Spalten Tor und Ergebnis, auch ohne Nr in der ersten Spalte" {
        $a = Get-SichtungAuswertung @("| Punkt | Tor | Ergebnis |", "|---|---|---|", "| Deckblatt | G3 | Nein |", "", "| # | **Tor** | Ergebnis (Ja/Nein) |", "|---|---|---|", "| 1 | G4 | Nein |", "| 2 | G5 | Ja |")
        Assert-Gleich ($a.Tore["G3"].NeinNr -join ",") "Deckblatt" "G3 NeinNr"
        Assert-Gleich ($a.Tore["G4"].NeinNr -join ",") "1" "G4 NeinNr"
        Assert-Gleich (Get-Zahlen $a "G5") "1/0/0/0" "G5"
    }

    It "hält Tornamen G1 bis G8 nicht für Prüfnummern" {
        $a = Get-SichtungAuswertung @("| Tor | Stand | Beleg |", "|---|---|---|", "| G8 | gesperrt | G3 bis G5 offen |", "| G6 | Nein | x |", "| G1 | Nein | x |")
        foreach ($tor in @("G3", "G4", "G5")) { Assert-Gleich (Get-Zahlen $a $tor) "0/0/0/0" $tor }
        Assert-Gleich $a.TorUnbekannt.Count 0 "TorUnbekannt"
    }

    It "übergeht eine Übersicht je Tor auch mit Spalte Ergebnis" {
        $a = Get-SichtungAuswertung @("| Tor | Name | Ergebnis | Nachweis |", "|---|---|---|---|", "| G1 Code | Code | bestanden | x |", "| G3 Layout | Layout | offen | x |", "| G8 | Freigabe | gesperrt | x |")
        foreach ($tor in @("G3", "G4", "G5")) { Assert-Gleich (Get-Zahlen $a $tor) "0/0/0/0" $tor }
        Assert-Gleich $a.TorUnbekannt.Count 0 "TorUnbekannt"
    }

    It "hält eine Datenzeile mit den Wörtern Tor und Ergebnis nicht für eine Kopfzeile" {
        $a = Get-SichtungAuswertung ($script:Kopf + @("| I01 | G5 | x | Ja | |", "| I02 | G5 | Tor | Nein | Ergebnis der Szene |", "| I03 | G5 | x | Nein | |"))
        Assert-Gleich (Get-Zahlen $a "G5") "1/2/0/0" "G5"
    }

    It "nimmt eine leere Liste an" {
        $a = Get-SichtungAuswertung @()
        Assert-Gleich (Get-Zahlen $a "G4") "0/0/0/0" "G4"
    }
}
