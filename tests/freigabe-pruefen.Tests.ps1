# Pester-Tests für scripts/freigabe-pruefen.ps1 und scripts/vorschau.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Die Tests laufen im temporären Mini-Projekt mit eigenem Git-Repository und
# einem lokalen Bare-Repository als origin. Kein Netzwerkzugriff, kein gh
# (-OhneGh), keine verschachtelten Pester-Läufe (-OhnePester).

Describe "freigabe-pruefen.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "freigabe"
        # Punkte der Sichtungsliste im Mini-Projekt: 6 Seiten in 3 Breiten und 3 Podcast-Folgen (G4),
        # 6 PDF (G3), 2 Inhalt und 3 Podcast-Folgen (G5). Legt der Testhelfer werkstatt.html oder systemlandschaft.html an, kommen je 3 dazu.
        $script:G4Punkte = 21 + $(if ($script:Platzhalter -contains "werkstatt.html") { 3 } else { 0 }) + $(if ($script:Platzhalter -contains "systemlandschaft.html") { 3 } else { 0 })
        $script:AllePunkte = $script:G4Punkte + 6 + 5

        # Mini-Projekt als Git-Repository auf einem gepushten Feature-Branch.
        # commit.gpgsign gilt nur im Wegwerf-Repository des Tests, damit die
        # Fixture-Commits ohne Signaturschlüssel entstehen.
        function New-FreigabeProjekt([string]$Ziel, [string]$Geschichte = "basis.html.fixture") {
            $projekt = New-MiniProjekt -Ziel $Ziel -Geschichte $Geschichte
            foreach ($skript in @("freigabe-pruefen.ps1", "sichtung-auswerten.ps1", "vorschau.ps1", "pruefe-paket.ps1")) {
                Copy-Item -LiteralPath (Join-Path $script:RepoRoot "scripts/$skript") -Destination (Join-Path $projekt "scripts/$skript")
            }
            # Platzhalter-JS aus dem Helfer sind kein gültiges JavaScript; für node --check ersetzen.
            foreach ($js in @("pdf-viewer.js", "story-viewer.js", "handout-viewer.js", "supabase-config.js", "systemlandschaft.js")) {
                Write-Utf8Datei (Join-Path $projekt "assets/js/$js") "// Platzhalter für Tests`n"
            }
            Write-Utf8Datei (Join-Path $projekt ".gitignore") "reports/`noutput/`n"
            $origin = "$Ziel-origin.git"
            $vorher = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                git init -q --bare $origin 2>&1 | Out-Null
                git -C $projekt init -q 2>&1 | Out-Null
                git -C $projekt config user.name "Test" 2>&1 | Out-Null
                git -C $projekt config user.email "test@example.invalid" 2>&1 | Out-Null
                git -C $projekt config commit.gpgsign false 2>&1 | Out-Null
                git -C $projekt config core.autocrlf false 2>&1 | Out-Null
                git -C $projekt checkout -q -b auftrag-test 2>&1 | Out-Null
                git -C $projekt add -A 2>&1 | Out-Null
                git -C $projekt commit -q -m "Testprojekt" 2>&1 | Out-Null
                git -C $projekt remote add origin $origin 2>&1 | Out-Null
                git -C $projekt push -q -u origin auftrag-test 2>&1 | Out-Null
                # origin/main für den Hinweis auf Rückstand anlegen (gleicher Stand).
                git -C $projekt push -q origin auftrag-test:main 2>&1 | Out-Null
                git -C $projekt fetch -q origin 2>&1 | Out-Null
            } finally {
                $ErrorActionPreference = $vorher
            }
            if (-not (Test-Path -LiteralPath (Join-Path $projekt ".git"))) { throw "Git-Repository im Mini-Projekt nicht angelegt." }
            return $projekt
        }

        function Get-Bericht([string]$Projekt, [string]$Name) {
            $pfad = Join-Path $Projekt "reports/$Name"
            if (-not (Test-Path -LiteralPath $pfad)) { throw "Bericht fehlt: $pfad" }
            return Get-Content -Raw -Encoding utf8 -LiteralPath $pfad
        }

        function Assert-NieBestanden([string]$Bericht) {
            foreach ($tor in @("G3", "G4", "G5", "G8")) {
                if ($Bericht -match "(?m)^\| $tor \|[^\n]*\| bestanden \|") { throw "$tor wurde als bestanden ausgegeben:`n$Bericht" }
            }
        }

        # Legt unter output/ftp ein kleines Upload-Paket wie aus build-upload.ps1 an
        # (UPLOAD-MANIFEST.txt mit SHA-256 je Datei, index.html, optional die vier
        # Ersatz-MP3). -FalscherHash verfälscht die Prüfsumme von index.html.
        function New-TestPaket([string]$Projekt, [string]$Name, [switch]$MitMp3, [switch]$OhneAudioZeile, [switch]$FalscherHash, [switch]$ArbeitsfassungZeile, [switch]$PdfZeile) {
            $ordner = Join-Path $TestDrive "paket-$Name"
            Write-Utf8Datei (Join-Path $ordner "index.html") "Platzhalter für Tests`n"
            if ($MitMp3) {
                foreach ($mp3 in $script:PodcastMp3) { Write-Utf8Datei (Join-Path $ordner "assets/audio/$mp3") "ID3 Ersatz-MP3 für Tests: $mp3`n" }
            }
            $manifest = @("RelingIT FTP-Upload-Paket", "Version: 1.02")
            if ($OhneAudioZeile) { $manifest += "Ohne Audio: Die Podcast-MP3 sind nicht enthalten, die Live-Dateien unter assets/audio bleiben unverändert." }
            if ($ArbeitsfassungZeile) { $manifest += "Arbeitsfassung: Probepaket, nicht hochladen." }
            if ($PdfZeile) { $manifest += "PDF-Deckblatt: nicht lesbar, Vermerk Arbeitsfassung nicht geprüft." }
            $manifest += ""
            foreach ($datei in (Get-ChildItem -LiteralPath $ordner -Recurse -File | Sort-Object FullName)) {
                $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $datei.FullName).Hash
                $relativ = $datei.FullName.Substring($ordner.Length + 1).Replace('\', '/')
                if ($FalscherHash -and $relativ -eq "index.html") { $hash = "0" * 64 }
                $manifest += "$hash  $relativ"
            }
            Write-Utf8Datei (Join-Path $ordner "UPLOAD-MANIFEST.txt") (($manifest -join "`n") + "`n")
            $ziel = Join-Path $Projekt "output/ftp"
            New-Item -ItemType Directory -Path $ziel -Force | Out-Null
            $zip = Join-Path $ziel "$Name.zip"
            Compress-Archive -Path (Join-Path $ordner "*") -DestinationPath $zip
            return $zip
        }

        function Set-SichtungErgebnis([string]$Projekt, [string]$Wert, [string]$NurNr = "") {
            $pfad = Join-Path $Projekt "reports/SICHTUNG-v1.02.md"
            $zeilen = Get-Content -Encoding utf8 -LiteralPath $pfad | ForEach-Object {
                if ($_ -match '^\| (?<nr>[WPI]\d{2}) \|' -and (-not $NurNr -or $Matches.nr -eq $NurNr)) { $_ -replace '\|  \|  \|$', "| $Wert | Test |" } else { $_ }
            }
            Write-Utf8Datei $pfad (($zeilen -join "`n") + "`n")
        }

        # Ergänzt das Mini-Projekt um Trailer, statische Seiten und zwei Einzelseiten.
        function Add-WeitereBereiche([string]$Projekt) {
            $index = Join-Path $Projekt "index.html"
            $html = (Get-Content -Raw -Encoding utf8 -LiteralPath $index) -replace '</body>', "<section class=`"trailer`" id=`"trailer`"></section>`n</body>"
            Write-Utf8Datei $index $html
            foreach ($seite in @("buch.html", "ueber.html", "werkstatt.html", "systemlandschaft.html", "ringbuch/index.html", "geschichten/index.html", "geschichten/a.html", "geschichten/b.html")) {
                Write-Utf8Datei (Join-Path $Projekt $seite) "Platzhalter für Tests`n"
            }
        }

        # Zeilen der Sichtungsliste zu einem Bereich (dritte Spalte).
        function Get-Punkte([string]$Liste, [string]$Bereich) {
            return @($Liste -split "`n" | Where-Object { $_ -match "^\| [WPI]\d{2,} \| G[345] \| $([regex]::Escape($Bereich)) \|" })
        }

        # Nacharbeit S1 zu R78 (Hilfsfunktion im BeforeAll, damit Pester 5 sie in der Ausführungsphase kennt):
        # Kein Prüfpunkt darf still übergangen werden. Je Fall ist sonst alles Ja; die zusätzliche
        # Nein-Zeile muss gezählt werden oder G8 sperren.
        function Get-BerichtMitListe([string]$Ziel, [string[]]$Zusatz) {
            $projekt = New-FreigabeProjekt $Ziel
            [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile)
            $liste = @(
                "# Sichtungsliste v1.02", "",
                "| Nr | Tor | Bereich | Ergebnis (Ja/Nein) | Bemerkung |",
                "|---|---|---|---|---|",
                "| W01 | G4 | Startseite | Ja | |",
                "| P01 | G3 | PDF | Ja | |",
                "| I01 | G5 | Szene | Ja | |", ""
            ) + $Zusatz
            Write-Utf8Datei (Join-Path $projekt "reports/SICHTUNG-v1.02.md") (($liste -join "`n") + "`n")
            [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
            return Get-Bericht $projekt "FREIGABE-v1.02.md"
        }
    }

    It "schreibt Freigabebericht und Sichtungsliste und gibt G3, G4, G5 und G8 nie als bestanden aus" {
        $projekt = New-FreigabeProjekt "$script:Basis-ok"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Erfolg $ergebnis "Ergebnis: keine automatische Prüfung nicht bestanden"

        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        foreach ($muster in @(
            '\| G1 \| ci-check\.ps1 \| bestanden \| Exit 0',
            '\| G1 \| node --check \| bestanden \|',
            '\| G1 \| Pester-Tests \| offen \| mit -OhnePester übersprungen',
            '\| G2 \| Kopfkommentar je Skript \| bestanden \|',
            '\| G3 \| Layout \| offen \|', '\| G4 \| UI \| offen \|', '\| G5 \| Inhalt \| offen \|',
            '\| G7 \| git status sauber \| bestanden \|',
            '\| G7 \| Feature-Branch, gleich Upstream \| bestanden \| Branch auftrag-test',
            '\| G8 \| Freigabe Bernd \| gesperrt \|'
        )) {
            if ($bericht -notmatch $muster) { throw "Muster '$muster' fehlt im Bericht:`n$bericht" }
        }
        Assert-NieBestanden $bericht

        $sichtung = Get-Bericht $projekt "SICHTUNG-v1.02.md"
        if ($sichtung -notmatch '\| Nr \| Tor \| Bereich \| Prüfpunkt \| Breite \| Ergebnis \(Ja/Nein\) \| Bemerkung \|') { throw "Spaltenkopf der Sichtungsliste fehlt." }
        $punkte = [regex]::Matches($sichtung, '(?m)^\| [WPI]\d{2} \|').Count
        if ($punkte -ne $script:AllePunkte) { throw "Erwartet $script:AllePunkte Prüfpunkte ($script:G4Punkte Webseiten, 6 PDF, 5 Inhalt), gefunden: $punkte" }
        foreach ($muster in @("Startseite", "Lesefassung", "Handout", "Datenschutz", "Impressum", "Podcast-Player", "390 px", "768 px", "1280 px",
            "PDF: Deckblatt", "PDF: Neue Szene", "PDF: Codebox", "PDF: SVG-Seite", "PDF: Mini-TOC", "PDF: Seitenzahl")) {
            if (-not $sichtung.Contains($muster)) { throw "Prüfpunkt '$muster' fehlt in der Sichtungsliste." }
        }

        # Die Berichte liegen in reports/ (ignoriert) und machen den Arbeitsbaum nicht unsauber.
        if (git -C $projekt status --porcelain) { throw "reports/ verändert git status." }
    }

    It "meldet einen unsauberen Arbeitsbaum unter G7 und endet mit Exit-Code 1" {
        $projekt = New-FreigabeProjekt "$script:Basis-unsauber"
        Write-Utf8Datei (Join-Path $projekt "notiz.txt") "nicht committet`n"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Fehlschlag $ergebnis "automatische Prüfung\(en\) nicht bestanden"
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G7 \| git status sauber \| nicht bestanden \| 1 Änderung\(en\): \?\? notiz\.txt') { throw "G7 meldet die Änderung nicht:`n$bericht" }
    }

    It "meldet einen Fehler aus ci-check.ps1 unter G1" {
        $projekt = New-FreigabeProjekt "$script:Basis-ci" -Geschichte "fehlender-anker.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Fehlschlag $ergebnis "nicht bestanden"
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G1 \| Code \| nicht bestanden \|') { throw "G1 nicht als nicht bestanden gemeldet:`n$bericht" }
        Assert-NieBestanden $bericht
    }

    It "überschreibt eine ausgefüllte Sichtungsliste nicht und lässt G3 bis G5 trotz Ja offen" {
        $projekt = New-FreigabeProjekt "$script:Basis-ja"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        Set-SichtungErgebnis $projekt "Ja"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Enthaelt $ergebnis "vorhanden, ausgewertet, nicht überschrieben"

        $sichtung = Get-Bericht $projekt "SICHTUNG-v1.02.md"
        if ([regex]::Matches($sichtung, '\| Ja \| Test \|').Count -ne $script:AllePunkte) { throw "Ausgefüllte Sichtungsliste wurde überschrieben." }
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch "\| G4 \| Sichtung Webseiten in 390, 768 und 1280 px \| offen \| SICHTUNG-v1\.02\.md: $script:G4Punkte Ja, 0 Nein, 0 leer von $script:G4Punkte; vollständig") { throw "G4-Auswertung fehlt:`n$bericht" }
        Assert-NieBestanden $bericht
        if (git -C $projekt status --porcelain) { throw "Zweiter Lauf verändert git status." }
    }

    It "sperrt G8, solange die Sichtung einen Nein-Punkt enthält" {
        $projekt = New-FreigabeProjekt "$script:Basis-nein"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        Set-SichtungErgebnis $projekt "Nein" "W01"
        Set-SichtungErgebnis $projekt "Ja"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch "SICHTUNG-v1\.02\.md: $($script:G4Punkte - 1) Ja, 1 Nein, 0 leer von $script:G4Punkte \(Nein: W01\)") { throw "Nein-Punkt nicht ausgewertet:`n$bericht" }
        if ($bericht -notmatch '\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*G4 Sichtung unvollständig \(1 Nein, 0 leer\)') { throw "G8 nicht wegen Nein gesperrt:`n$bericht" }
        Assert-NieBestanden $bericht
    }

    It "sperrt G8, solange die Sichtung einen leeren Punkt enthält" {
        $projekt = New-FreigabeProjekt "$script:Basis-leer"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        # W01 bekommt nur eine Bemerkung, das Ergebnis bleibt leer; alle anderen Punkte Ja.
        Set-SichtungErgebnis $projekt "" "W01"
        Set-SichtungErgebnis $projekt "Ja"
        $sichtung = Get-Bericht $projekt "SICHTUNG-v1.02.md"
        if ($sichtung -notmatch '(?m)^\| W01 \|[^\n]*\|  \| Test \|$') { throw "W01 nicht leer vorbereitet:`n$sichtung" }
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch "\| G4 \| Sichtung Webseiten in 390, 768 und 1280 px \| offen \| SICHTUNG-v1\.02\.md: $($script:G4Punkte - 1) Ja, 0 Nein, 1 leer von $script:G4Punkte \|") { throw "Leerer Punkt nicht ausgewertet:`n$bericht" }
        if ($bericht -notmatch '\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*G4 Sichtung unvollständig \(0 Nein, 1 leer\)') { throw "G8 nicht wegen leerem Punkt gesperrt:`n$bericht" }
        Assert-NieBestanden $bericht
    }

    It "liest Tor und Ergebnis aus der Kopfzeile, auch bei 8 Spalten (R78)" {
        $projekt = New-FreigabeProjekt "$script:Basis-achtspalten"
        # Von Hand vorbereitete Liste mit zusätzlicher Spalte Adresse: Ergebnis steht in Spalte 7, nicht 6.
        $liste = @(
            "# Sichtungsliste v1.02", "",
            "| Nr | Tor | Bereich | Adresse | Prüfpunkt | Breite | Ergebnis (Ja/Nein) | Bemerkung |",
            "|---|---|---|---|---|---|---|---|",
            "| W01 | G4 | Startseite | /index.html | Kopf | 390 px | Ja | |",
            "| W02 | G4 | Startseite | /index.html | Kopf | 768 px | Nein | Bildlauf |",
            "", "| Nr | Tor | Bereich | Stelle | Prüfpunkt | Ergebnis (Ja/Nein) | Bemerkung |",
            "|---|---|---|---|---|---|---|",
            "| P01 | G3 | PDF: Deckblatt | Seite 1 | Version stimmt | Ja | |",
            "| I01 | G5 | Neue Szene | Kapitel 1 | gelesen | Ja | |"
        )
        Write-Utf8Datei (Join-Path $projekt "reports/SICHTUNG-v1.02.md") (($liste -join "`n") + "`n")
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch 'SICHTUNG-v1\.02\.md: 1 Ja, 1 Nein, 0 leer von 2 \(Nein: W02\)') { throw "8-Spalten-Liste falsch ausgewertet:`n$bericht" }
        if ($bericht -notmatch '\| G3 \| Sichtung PDF \| offen \| SICHTUNG-v1\.02\.md: 1 Ja, 0 Nein, 0 leer von 1; vollständig') { throw "G3 falsch ausgewertet:`n$bericht" }
        if ($bericht -notmatch '\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*G4 Sichtung unvollständig \(1 Nein, 0 leer\)') { throw "G8 nicht wegen W02 gesperrt:`n$bericht" }
        Assert-NieBestanden $bericht
    }

    It "übergeht Hilfstabellen und sperrt G8 bei Prüfpunkten ohne Ergebnis-Spalte (R78)" {
        $projekt = New-FreigabeProjekt "$script:Basis-hilfstabelle"
        $liste = @(
            "# Sichtungsliste v1.02", "",
            "| Punkt | Stelle | Seite |", "| --- | --- | --- |",
            "| P09 | Personenliste | 4 |",
            "", "| Nr | Tor | Bereich | Prüfpunkt | Breite | Ergebnis (Ja/Nein) | Bemerkung |",
            "|---|---|---|---|---|---|---|",
            "| W01 | G4 | Startseite | Kopf | 390 px | Ja | |",
            "", "| Nr | Tor | Bereich | Prüfpunkt |", "|---|---|---|---|",
            "| W02 | G4 | Startseite | Kopf |",
            "", "| Nr | Tor | Bereich | Stelle | Prüfpunkt | Ergebnis (Ja/Nein) | Bemerkung |",
            "|---|---|---|---|---|---|---|",
            "| P01 | G3 | PDF: Deckblatt | Seite 1 | Version stimmt | Ja | |",
            "| I01 | G5 | Neue Szene | Kapitel 1 | gelesen | Ja | |"
        )
        Write-Utf8Datei (Join-Path $projekt "reports/SICHTUNG-v1.02.md") (($liste -join "`n") + "`n")
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        # P09 aus der Hilfstabelle zählt nicht; W02 ohne Ergebnis-Spalte ist unlesbar und sperrt G8.
        if ($bericht -notmatch 'SICHTUNG-v1\.02\.md: 1 Ja, 0 Nein, 0 leer von 1; vollständig') { throw "Hilfstabelle mitgezählt:`n$bericht" }
        if ($bericht -notmatch 'SICHTUNG-v1\.02\.md: 1 Ja, 0 Nein, 0 leer, 1 unlesbar von 2 \(unlesbar, Ergebnis-Spalte nicht gefunden: W02\)') { throw "Unlesbarer Punkt nicht gemeldet:`n$bericht" }
        if ($bericht -notmatch '\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*G4 Sichtung unvollständig \(0 Nein, 0 leer, 1 unlesbar\)') { throw "G8 nicht wegen unlesbarem Punkt gesperrt:`n$bericht" }
        Assert-NieBestanden $bericht
    }

    It "sperrt G8 bei einem Prüfpunkt, dessen Tor nicht erkannt wird (S1)" {
        # Andere Kopfzeile (keine Spalte Tor) und unbekannter Wert in der Spalte Tor.
        $bericht = Get-BerichtMitListe "$script:Basis-s1unbekannt" @(
            "| Nr | Freigabetor | Bereich | Ergebnis |", "|---|---|---|---|",
            "| W02 | G4 | Startseite | Nein |",
            "", "| Nr | Tor | Bereich | Ergebnis |", "|---|---|---|---|",
            "| W03 | G4 UI | Startseite | Nein |")
        if ($bericht -notmatch '(?m)^\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*Sichtungsliste: Tor nicht erkannt bei W02, W03') { throw "G8 nicht wegen unbekanntem Tor gesperrt:`n$bericht" }
        Assert-NieBestanden $bericht
    }

    It "lässt G8 offen, wenn alle Prüfpunkte lesbar Ja sind (S1, Gegenprobe)" {
        $bericht = Get-BerichtMitListe "$script:Basis-s1allesja" @(
            "| Punkt | Stelle | Seite |", "|---|---|---|", "| P09 | Personenliste | 4 |",
            "", "Hinweis: Breite | Höhe frei wählbar.")
        if ($bericht -match 'Tor nicht erkannt') { throw "Hilfstabelle oder Fließtext als Prüfpunkt gewertet:`n$bericht" }
        if ($bericht -notmatch '\| G4 \| Sichtung Webseiten in 390, 768 und 1280 px \| offen \| SICHTUNG-v1\.02\.md: 1 Ja, 0 Nein, 0 leer von 1; vollständig') { throw "G4 falsch:`n$bericht" }
        if ($bericht -match '(?m)^\| G8 \|[^\n]*G[345] Sichtung') { throw "G8 wegen Sichtung gesperrt:`n$bericht" }
    }

    # Nacharbeit S2 zu R68 (Entscheidung Product Owner 27.11.2026).
    It "prüft bei -Paket <Ordner> das gleichnamige ZIP daneben (S2)" {
        $projekt = New-FreigabeProjekt "$script:Basis-s2ordner"
        $zip = New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile
        $ordner = $zip -replace '\.zip$', ''
        Expand-Archive -LiteralPath $zip -DestinationPath $ordner
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh", "-Paket", "$ordner\"))
        $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch "\| G6 \| Upload-Paket gegen Manifest \| bestanden \| relingit-upload-v1\.02-2026-11-07-ohne-audio\.zip, SHA-256 $hash, 2 Einträge") { throw "ZIP neben dem Ordner nicht geprüft:`n$bericht" }
        if ($bericht -notmatch 'geprüft wurde das ZIP neben dem übergebenen Ordner') { throw "Hinweis auf das geprüfte ZIP fehlt:`n$bericht" }
    }

    It "lässt die Paketprüfung bei einem Ordner ohne ZIP daneben offen (S2)" {
        $projekt = New-FreigabeProjekt "$script:Basis-s2ohnezip"
        $ordner = Join-Path $TestDrive "nur-ordner"
        Write-Utf8Datei (Join-Path $ordner "index.html") "Platzhalter für Tests`n"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh", "-Paket", $ordner))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Upload-Paket gegen Manifest \| offen \| Paket nur-ordner ist ein Ordner; nur-ordner\.zip daneben fehlt') { throw "Ordner ohne ZIP nicht offen:`n$bericht" }
        if ($bericht -notmatch '(?m)^\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*G6 offen') { throw "G8 nicht gesperrt:`n$bericht" }
    }

    It "legt den Download-Link für das Handout auf Startseite und handout-pdf.html (W07 bis W09, R78)" {
        $projekt = New-FreigabeProjekt "$script:Basis-handout"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $sichtung = Get-Bericht $projekt "SICHTUNG-v1.02.md"
        foreach ($nr in @("W07", "W08", "W09")) {
            if ($sichtung -notmatch "(?m)^\| $nr \| G4 \| Handout \| handout\.html: Handout lädt; Download-Link auf index\.html \(Abschnitt Handout\) und handout-pdf\.html vorhanden \|") { throw "$nr nennt die Fundstelle des Download-Links nicht richtig:`n$sichtung" }
        }
    }

    It "nimmt Trailer, statische Seiten, Einzelseiten und jede Podcast-Folge auf, und die Auswertung zählt jeden Punkt" {
        $projekt = New-FreigabeProjekt "$script:Basis-bereiche"
        Add-WeitereBereiche $projekt
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $sichtung = Get-Bericht $projekt "SICHTUNG-v1.02.md"

        # Je Bereich: Text des Prüfpunkts und Breiten.
        $alle = @("390 px", "768 px", "1280 px")
        foreach ($soll in @(
            @("Trailer", "index.html, Abschnitt Trailer: Poster sichtbar, startet erst nach Klick", $alle),
            @("Buch-Seite", "buch.html: vollständig lesbar", $alle),
            @("Über-Seite", "ueber.html: vollständig lesbar", $alle),
            @("Geschichten-Übersicht", "geschichten/index.html: vollständig lesbar", $alle),
            @("Werkstatt", "werkstatt.html: vollständig lesbar", $alle),
            @("Systemlandschaft", "systemlandschaft.html: vollständig lesbar", $alle),
            @("Ringbuch", "ringbuch/index.html: vollständig lesbar", $alle),
            @("Einzelseite 1", "eine Seite unter geschichten/", $alle),
            @("Einzelseite 2", "eine andere Seite unter geschichten/", @("1280 px"))
        )) {
            $punkte = @(Get-Punkte $sichtung $soll[0])
            if ($punkte.Count -ne $soll[2].Count) { throw "$($soll[0]): $($soll[2].Count) Punkte erwartet, gefunden $($punkte.Count):`n$sichtung" }
            for ($i = 0; $i -lt $punkte.Count; $i++) {
                if (-not $punkte[$i].Contains("| G4 | $($soll[0]) | $($soll[1])") -or -not $punkte[$i].EndsWith("| $($soll[2][$i]) |  |  |")) { throw "$($soll[0]) falsch: $($punkte[$i])" }
            }
        }
        # Je Folge aus SHA256SUMS.txt ein Punkt G4 (Player, Download, Quellenangabe) und ein Punkt G5 (angehört).
        $folgen = @(Get-Punkte $sichtung "Podcast-Folge")
        if ($folgen.Count -ne 2 * $script:PodcastMp3.Count) { throw "Falsche Zahl der Punkte je Folge: $($folgen.Count)`n$sichtung" }
        $summen = Get-Content -Encoding utf8 -LiteralPath (Join-Path $projekt "assets/audio/SHA256SUMS.txt")
        foreach ($mp3 in $script:PodcastMp3) {
            $g4 = @($folgen | Where-Object { $_.Contains("| G4 |") -and $_.Contains("${mp3}: spielt im Player ab, Download-Link lädt diese MP3, Quellenangabe sichtbar | 1280 px |") })
            $hash = ($summen | Where-Object { $_ -match "^[0-9a-f]{64}  $([regex]::Escape($mp3))$" }).Substring(0, 8)
            $g5 = @($folgen | Where-Object { $_.Contains("| G5 |") -and $_.Contains("$mp3 (SHA-256 $hash…) ganz angehört; unveränderte Folge (gleiche SHA-256): frühere Sichtung genügt, Version in die Bemerkung |") })
            if ($g4.Count -ne 1 -or $g5.Count -ne 1) { throw "Punkte zu $mp3 fehlen oder doppelt:`n$sichtung" }
        }

        # sichtung-auswerten.ps1 zählt die neue Liste vollständig: 18 feste, 25 weitere und 3 Folgen (G4), 6 G3, 5 G5.
        . (Join-Path $script:RepoRoot "scripts/sichtung-auswerten.ps1")
        $soll = @{ G3 = 6; G4 = 46; G5 = 5 }
        $leer = Get-SichtungAuswertung @($sichtung -split "`n")
        Set-SichtungErgebnis $projekt "Ja"
        $ja = Get-SichtungAuswertung @((Get-Bericht $projekt "SICHTUNG-v1.02.md") -split "`n")
        foreach ($tor in $soll.Keys) {
            if ($leer.Tore[$tor].Leer -ne $soll[$tor] -or $leer.Tore[$tor].Unlesbar -ne 0) { throw "$tor leer: $($leer.Tore[$tor].Leer) statt $($soll[$tor])" }
            if ($ja.Tore[$tor].Ja -ne $soll[$tor] -or $ja.Tore[$tor].Leer -ne 0) { throw "$tor Ja: $($ja.Tore[$tor].Ja) statt $($soll[$tor])" }
        }
        if ($leer.TorUnbekannt.Count -ne 0 -or $ja.TorUnbekannt.Count -ne 0) { throw "Punkte ohne erkanntes Tor." }
        $nummern = @([regex]::Matches($sichtung, '(?m)^\| (?<nr>[WPI]\d+) \|') | ForEach-Object { $_.Groups['nr'].Value })
        if ($nummern.Count -ne 57 -or @($nummern | Select-Object -Unique).Count -ne 57) { throw "Nummern nicht vollständig oder doppelt: $($nummern -join ', ')" }
    }

    It "lässt den Punkt eines Bereichs weg, der im Projekt fehlt" {
        $projekt = New-FreigabeProjekt "$script:Basis-ohnebereiche"
        # Übersicht und nur eine Einzelseite: Die Übersicht zählt nicht als Einzelseite, Einzelseite 2 entfällt.
        Write-Utf8Datei (Join-Path $projekt "geschichten/index.html") "Platzhalter für Tests`n"
        Write-Utf8Datei (Join-Path $projekt "geschichten/a.html") "Platzhalter für Tests`n"
        foreach ($datei in @("werkstatt.html", "systemlandschaft.html", "assets/audio/SHA256SUMS.txt")) {
            $pfad = Join-Path $projekt $datei
            if (Test-Path -LiteralPath $pfad) { Remove-Item -LiteralPath $pfad }
        }
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $sichtung = Get-Bericht $projekt "SICHTUNG-v1.02.md"
        foreach ($bereich in @("Trailer", "Buch-Seite", "Über-Seite", "Werkstatt", "Systemlandschaft", "Einzelseite 2", "Podcast-Folge")) {
            if (@(Get-Punkte $sichtung $bereich).Count -ne 0) { throw "$bereich steht trotz fehlender Datei in der Liste:`n$sichtung" }
        }
        foreach ($bereich in @("Geschichten-Übersicht", "Einzelseite 1")) {
            if (@(Get-Punkte $sichtung $bereich).Count -ne 3) { throw "$bereich fehlt:`n$sichtung" }
        }
        $punkte = [regex]::Matches($sichtung, '(?m)^\| [WPI]\d+ \|').Count
        if ($punkte -ne 32) { throw "Erwartet 32 Prüfpunkte (18 feste, 3 Übersicht, 3 Einzelseite 1, 6 PDF, 2 Inhalt), gefunden: $punkte" }
    }

    It "ergänzt eine vorhandene Sichtungsliste nicht, auch wenn neue Bereiche dazukommen" {
        $projekt = New-FreigabeProjekt "$script:Basis-vorhanden"
        $pfad = Join-Path $projekt "reports/SICHTUNG-v1.02.md"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $vorher = (Get-FileHash -Algorithm SHA256 -LiteralPath $pfad).Hash
        Add-WeitereBereiche $projekt
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Enthaelt $ergebnis "vorhanden, ausgewertet, nicht überschrieben"
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $pfad).Hash -ne $vorher) { throw "Vorhandene Sichtungsliste wurde verändert." }
    }

    It "prüft das Upload-Paket mit pruefe-paket.ps1 und nennt Hash und Einträge (R68)" {
        $projekt = New-FreigabeProjekt "$script:Basis-paket"
        $zip = New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch "\| G6 \| Upload-Paket gegen Manifest \| bestanden \| relingit-upload-v1\.02-2026-11-07-ohne-audio\.zip, SHA-256 $hash, 2 Einträge; jede Datei gleich UPLOAD-MANIFEST\.txt") { throw "Paketprüfung fehlt oder falsch:`n$bericht" }
        if ($bericht -notmatch "Upload-Paket: relingit-upload-v1\.02-2026-11-07-ohne-audio\.zip, SHA-256 $hash, 2 Einträge\.") { throw "Paketzeile im Gesamtergebnis fehlt:`n$bericht" }
    }

    It "meldet ein Paket mit abweichender Prüfsumme unter G6 als nicht bestanden (R68)" {
        $projekt = New-FreigabeProjekt "$script:Basis-paketfalsch"
        [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile -FalscherHash)
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Fehlschlag $ergebnis "automatische Prüfung\(en\) nicht bestanden"
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Upload-Paket gegen Manifest \| nicht bestanden \|[^\n]*pruefe-paket\.ps1 Exit 1') { throw "Abweichung nicht gemeldet:`n$bericht" }
    }

    It "meldet ein Probepaket einer Arbeitsfassung unter G6 als nicht bestanden: <Fall>" -TestCases @(
        @{ Fall = "nur im Namen"; Kennung = "name"; Name = "relingit-upload-v1.02-2026-11-07-arbeitsfassung-ohne-audio"; Zeile = $false },
        @{ Fall = "nur im Manifest (umbenannt)"; Kennung = "manifest"; Name = "relingit-upload-v1.02-2026-11-07-ohne-audio"; Zeile = $true }
    ) {
        param($Fall, $Kennung, $Name, $Zeile)
        $projekt = New-FreigabeProjekt "$script:Basis-probepaket-$Kennung"
        [void](New-TestPaket $projekt $Name -OhneAudioZeile -ArbeitsfassungZeile:$Zeile)
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Fehlschlag $ergebnis "automatische Prüfung\(en\) nicht bestanden"
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Upload-Paket gegen Manifest \| nicht bestanden \|[^\n]*Probepaket einer Arbeitsfassung') { throw "Probepaket nicht gemeldet:`n$bericht" }
    }

    It "lässt G6 offen, wenn das Deckblatt der PDF beim Bauen nicht lesbar war" {
        $projekt = New-FreigabeProjekt "$script:Basis-pdfungeprueft"
        [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile -PdfZeile)
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Upload-Paket gegen Manifest \| offen \|[^\n]*Deckblatt der PDF') { throw "Ungeprüftes Deckblatt nicht als offen gemeldet:`n$bericht" }
    }

    It "lässt die Paketprüfung ohne Paket offen und sperrt damit G8 (R68)" {
        $projekt = New-FreigabeProjekt "$script:Basis-ohnepaket"
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Upload-Paket gegen Manifest \| offen \| kein Upload-Paket gefunden') { throw "Fehlendes Paket nicht als offen gemeldet:`n$bericht" }
        if ($bericht -notmatch '(?m)^\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*G6 offen') { throw "G8 trotz fehlendem Paket nicht gesperrt:`n$bericht" }
    }

    Context "Lauf auf main (R68)" {
        BeforeAll {
            # Ersatz für gh: liefert zu jedem Commit einen gemergten PR #7 und den
            # Review-Status aus FREIGABE_TEST_REVIEW. Nur im Wegwerf-Ordner des Tests.
            $script:FakeGh = Join-Path $TestDrive "fake-gh"
            New-Item -ItemType Directory -Path $script:FakeGh -Force | Out-Null
            $fake = @'
if ($args[0] -eq "api") { Write-Output '[{"number":7,"merged_at":"2026-11-27T05:00:00Z","html_url":"https://example.invalid/pull/7","base":{"ref":"main"}}]'; exit 0 }
if ($args[0] -eq "pr" -and $args[1] -eq "view") { Write-Output ('{"reviewDecision":"' + $env:FREIGABE_TEST_REVIEW + '"}'); exit 0 }
Write-Output "unerwarteter Aufruf: $($args -join ' ')"; exit 1
'@
            Write-Utf8Datei (Join-Path $script:FakeGh "gh.ps1") $fake

            function New-MainProjekt([string]$Ziel) {
                $projekt = New-FreigabeProjekt $Ziel
                [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile)
                $vorher = $ErrorActionPreference; $ErrorActionPreference = "Continue"
                try { git -C $projekt checkout -q -b main origin/main 2>&1 | Out-Null } finally { $ErrorActionPreference = $vorher }
                return $projekt
            }
            function Invoke-MitFakeGh([string]$Projekt, [string]$Review) {
                $pfadVorher = $env:PATH
                $env:PATH = "$script:FakeGh$([IO.Path]::PathSeparator)$env:PATH"
                $env:FREIGABE_TEST_REVIEW = $Review
                try { return Invoke-MiniSkript -Projekt $Projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester") }
                finally { $env:PATH = $pfadVorher; Remove-Item Env:FREIGABE_TEST_REVIEW -ErrorAction SilentlyContinue }
            }
        }

        It "wertet G2 und G7 mit Verweis auf den gemergten PR als nicht zutreffend und lässt G8 gesperrt" {
            $projekt = New-MainProjekt "$script:Basis-main"
            [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
            Set-SichtungErgebnis $projekt "Ja"
            $ergebnis = Invoke-MitFakeGh $projekt "APPROVED"
            Assert-Erfolg $ergebnis "Ergebnis: keine automatische Prüfung nicht bestanden"
            $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
            foreach ($muster in @(
                '\| G7 \| Feature-Branch, gleich Upstream \| nicht zutreffend \| Branch main, HEAD [0-9a-f]+ = origin/main, gemergt mit PR #7, gemergt 2026-11-27T05:00:00Z',
                '\| G7 \| Pull Request offen, kein Draft, Checks grün \| nicht zutreffend \| Lauf auf main; PR #7',
                '\| G2 \| Review ohne Änderungswunsch \| nicht zutreffend \| Lauf auf main; gemergter PR #7: APPROVED',
                '\| G8 \| Freigabe durch Bernd \| gesperrt \|[^\n]*Lauf auf main: G8 wird auf dem Feature-Branch vor dem Merge erteilt'
            )) {
                if ($bericht -notmatch $muster) { throw "Muster '$muster' fehlt:`n$bericht" }
            }
            # Die alten Sperrgründe aus Befund F2 dürfen nicht mehr erscheinen.
            if ($bericht -match '(?m)^\| G8 \|[^\n]*G(2|7) (offen|nicht bestanden)') { throw "G2 oder G7 sperren G8 auf main weiterhin:`n$bericht" }
            Assert-NieBestanden $bericht
        }

        It "meldet einen gemergten PR mit Änderungswunsch unter G2 als nicht bestanden" {
            $projekt = New-MainProjekt "$script:Basis-mainreview"
            $ergebnis = Invoke-MitFakeGh $projekt "CHANGES_REQUESTED"
            Assert-Fehlschlag $ergebnis "automatische Prüfung\(en\) nicht bestanden"
            $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
            if ($bericht -notmatch '\| G2 \| Review ohne Änderungswunsch \| nicht bestanden \| gemergter PR #7: CHANGES_REQUESTED') { throw "Änderungswunsch nicht gemeldet:`n$bericht" }
        }

        It "lässt G2 und G7 ohne gh offen statt nicht zutreffend" {
            $projekt = New-MainProjekt "$script:Basis-mainohnegh"
            [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
            $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
            if ($bericht -notmatch '\| G7 \| Feature-Branch, gleich Upstream \| offen \| Branch main, HEAD [0-9a-f]+ = origin/main; Verweis auf den gemergten Pull Request fehlt \(mit -OhneGh übersprungen\)') { throw "G7 auf main ohne gh nicht offen:`n$bericht" }
            if ($bericht -match 'nicht zutreffend \| Lauf auf main') { throw "Ohne gh als nicht zutreffend gewertet:`n$bericht" }
        }
    }

    It "wertet die MP3-Prüfung bei einem Paket ohne Audio als nicht zutreffend, ohne G8 zu sperren" {
        $projekt = New-FreigabeProjekt "$script:Basis-ohneaudio"
        [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -OhneAudioZeile)
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Erfolg $ergebnis "Ergebnis: keine automatische Prüfung nicht bestanden"
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Podcast-MP3 gegen SHA256SUMS\.txt \| nicht zutreffend \| Paket relingit-upload-v1\.02-2026-11-07-ohne-audio\.zip enthält keine Podcast-MP3 \(ohne Audio\)') { throw "G6 nicht als nicht zutreffend gemeldet:`n$bericht" }
        if ($bericht -match '0 von 4 passend') { throw "MP3-Prüfung trotz Paket ohne Audio ausgeführt:`n$bericht" }
        if ($bericht -match '(?m)^\| G8 \| Freigabe durch Bernd \|[^
]*G6 nicht zutreffend') { throw "G8 wegen nicht zutreffend gesperrt:`n$bericht" }
        if ($bericht -match '\| G6 \| Lokale Vorschau möglich \| bestanden \|') {
            # Mit Python ist G6 insgesamt bestanden und kein Sperrgrund für G8.
            if ($bericht -notmatch '\| G6 \| Lokal \| bestanden \|') { throw "G6 insgesamt nicht bestanden:`n$bericht" }
            if ($bericht -match '(?m)^\| G8 \| Freigabe durch Bernd \|[^
]*G6 ') { throw "G6 sperrt G8:`n$bericht" }
        }
        Assert-NieBestanden $bericht
        if (git -C $projekt status --porcelain) { throw "output/ verändert git status." }
    }

    It "erkennt ein Paket ohne Audio auch am Manifest, wenn es mit -Paket übergeben wird" {
        $projekt = New-FreigabeProjekt "$script:Basis-manifest"
        $zip = New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-probe" -OhneAudioZeile
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh", "-Paket", $zip))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Podcast-MP3 gegen SHA256SUMS\.txt \| nicht zutreffend \| Paket relingit-upload-v1\.02-2026-11-07-probe\.zip') { throw "Manifest-Zeile Ohne Audio nicht erkannt:`n$bericht" }
    }

    It "prüft bei einem Paket mit Audio die MP3 weiter gegen SHA256SUMS.txt" {
        $projekt = New-FreigabeProjekt "$script:Basis-mitaudio"
        [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07" -MitMp3)
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Podcast-MP3 gegen SHA256SUMS\.txt \| offen \| Paket relingit-upload-v1\.02-2026-11-07\.zip mit Audio; 0 von 3 passend; nicht vorhanden in ') { throw "MP3 ohne lokale Dateien nicht als offen gemeldet:`n$bericht" }
        if ($bericht -notmatch '(?m)^\| G8 \| Freigabe durch Bernd \| gesperrt \|[^
]*G6 offen') { throw "G8 nicht wegen G6 gesperrt:`n$bericht" }

        # Mit passenden lokalen MP3 bestanden (Verhalten wie vor R54; G7 ist hier wegen der neuen Dateien egal).
        New-PodcastMp3 -Projekt $projekt -PruefsummenAnpassen
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh"))
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Podcast-MP3 gegen SHA256SUMS\.txt \| bestanden \| Paket relingit-upload-v1\.02-2026-11-07\.zip mit Audio; 3 von 3 passend \|') { throw "Passende MP3 nicht als bestanden gemeldet:`n$bericht" }
    }

    It "meldet ein als ohne Audio gekennzeichnetes Paket mit MP3 als nicht bestanden" {
        $projekt = New-FreigabeProjekt "$script:Basis-widerspruch"
        [void](New-TestPaket $projekt "relingit-upload-v1.02-2026-11-07-ohne-audio" -MitMp3)
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente @("-OhnePester", "-OhneGh")
        Assert-Fehlschlag $ergebnis "automatische Prüfung\(en\) nicht bestanden"
        $bericht = Get-Bericht $projekt "FREIGABE-v1.02.md"
        if ($bericht -notmatch '\| G6 \| Podcast-MP3 gegen SHA256SUMS\.txt \| nicht bestanden \| Paket relingit-upload-v1\.02-2026-11-07-ohne-audio\.zip ist als ohne Audio gekennzeichnet, enthält aber 3 MP3') { throw "Widerspruch nicht gemeldet:`n$bericht" }
    }
}

Describe "vorschau.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
    }

    It "baut mit -NurBauen eine Kopie außerhalb des Projekts mit abgeschalteter Supabase-Konfiguration" {
        $projekt = New-MiniProjekt -Ziel (Join-Path $TestDrive "vorschau")
        Copy-Item -LiteralPath (Join-Path $script:RepoRoot "scripts/vorschau.ps1") -Destination (Join-Path $projekt "scripts/vorschau.ps1")
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "vorschau.ps1" -Argumente @("-NurBauen")
        Assert-Erfolg $ergebnis "Vorschau gebaut: .*Supabase in der Kopie abgeschaltet"
        Assert-Enthaelt $ergebnis "Hinweis: 3 Datei\(en\) nicht vorhanden, übersprungen: assets/audio/v1-43-01-ki-praxis-statt-hype"
        $ziel = ($ergebnis.Ausgabe -split "`n" | Select-Object -Last 1).Trim()
        try {
            if (-not (Test-Path -LiteralPath (Join-Path $ziel "index.html"))) { throw "index.html fehlt in der Vorschau: $ziel" }
            if (-not (Test-Path -LiteralPath (Join-Path $ziel "story/current/geschichte.pdf"))) { throw "geschichte.pdf fehlt in der Vorschau." }
            if ($ziel.StartsWith($projekt, [System.StringComparison]::OrdinalIgnoreCase)) { throw "Vorschau liegt im Projekt: $ziel" }
            $konfiguration = Get-Content -Raw -LiteralPath (Join-Path $ziel "assets/js/supabase-config.js")
            if ($konfiguration -notmatch 'url: "", publishableKey: ""') { throw "Supabase-Konfiguration nicht geleert:`n$konfiguration" }
            if (Test-Path -LiteralPath (Join-Path $ziel "source")) { throw "source/ wurde in die Vorschau kopiert." }
        } finally {
            if ($ziel -and (Test-Path -LiteralPath $ziel)) { Remove-Item -LiteralPath $ziel -Recurse -Force }
        }
    }
}
