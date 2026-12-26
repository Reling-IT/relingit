# Pester-Tests für scripts/publish-release.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Die Prüfung der PDF-Version braucht pdftotext (Poppler); ohne pdftotext
# werden die Tests übersprungen.

$ohnePdfToText = -not (Get-Command pdftotext -ErrorAction SilentlyContinue)

Describe "publish-release.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "publish-release"
    }

    It "bricht ab, wenn die PDF eine andere Deckblatt-Version trägt als die HTML" -Skip:$ohnePdfToText {
        # HTML-Quelle: Version 1.02; neue PDF unter source/: Version 1.01.
        $projekt = New-MiniProjekt -Ziel "$script:Basis-abweichend"
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot "fixtures/pdf/deckblatt-v1.01.pdf") `
            -Destination (Join-Path $projekt "source/Die-Fahrt-zum-Kunden.pdf") -Force
        $veroeffentlicht = Join-Path $projekt "story/current/geschichte.pdf"
        $hashVorher = (Get-FileHash -Algorithm SHA256 -LiteralPath $veroeffentlicht).Hash

        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-PageCount", "1")

        Assert-Fehlschlag $ergebnis "PDF passt nicht zur HTML-Quelle: source/Die-Fahrt-zum-Kunden\.pdf trägt Version 1\.01, source/fahrt-zum-kunden\.html Version 1\.02"
        # Abbruch vor dem Kopieren: die veröffentlichte PDF bleibt unverändert.
        $hashNachher = (Get-FileHash -Algorithm SHA256 -LiteralPath $veroeffentlicht).Hash
        if ($hashNachher -ne $hashVorher) { throw "story/current/geschichte.pdf wurde trotz Abbruch ersetzt." }
    }

    It "akzeptiert eine PDF mit passender Deckblatt-Version (Gegenprobe)" -Skip:$ohnePdfToText {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-passend"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-PageCount", "1")
        # Der weitere Lauf (Paketbau) bricht im Mini-Projekt ab, weil die
        # Podcast-Dateien fehlen. Geprüft wird nur, dass die PDF-Prüfung bestanden ist.
        Assert-Enthaelt $ergebnis "OK: PDF-Deckblatt trägt Version 1\.02 wie die HTML-Quelle\."
        # R49: Das Mini-Projekt hat kein archive/ftp-packages; die Meldung läuft ohne Fehler.
        Assert-Enthaelt $ergebnis "Aufbewahrung archive/ftp-packages: Ordner fehlt, nichts zu melden\."
    }
}

# PDF-Erzeugung als abschaltbarer Schritt (R103). Es wird nie echt gerendert:
# scripts/pdf enthält im Mini-Projekt Attrappen, die nur Python 3 brauchen. Sie
# schreiben ihren Aufruf in aufrufe.txt und kopieren eine Fixture-PDF.
Describe "publish-release.ps1: PDF-Erzeugung (-PdfErzeugen)" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        . (Join-Path (Split-Path -Parent $PSScriptRoot) "scripts/gemeinsam.ps1")
        $gefunden = Get-Python3Aufruf
        if (-not $gefunden) { throw "Python 3 wird für die Attrappen der PDF-Werkzeuge benötigt." }
        $script:PythonPfad = "$(& $gefunden.Befehl @($gefunden.Vorab) -c 'import sys; print(sys.executable)')".Trim()
        $script:PdfPythonVorher = $env:RELINGIT_PDF_PYTHON
        $script:TempVorher = @{ TEMP = $env:TEMP; TMP = $env:TMP; TMPDIR = $env:TMPDIR }

        # source und story/current tragen zu Beginn die alte PDF (Version 1.01),
        # die Attrappe liefert standardmäßig die neue (Version 1.02).
        function New-PdfProjekt {
            param(
                [string]$Name,
                [string]$NeuePdf = "deckblatt-v1.02.pdf",
                [string]$AltePdf = "deckblatt-v1.01.pdf",
                [int]$Seiten = 1,
                [int]$RenderExit = 0,
                [int]$LayoutExit = 0,
                [switch]$OhneDatei
            )
            $projekt = New-MiniProjekt -Ziel (Join-Path $TestDrive "pdf-$Name")
            $alt = Join-Path $PSScriptRoot "fixtures/pdf/$AltePdf"
            foreach ($relativ in @("source/Die-Fahrt-zum-Kunden.pdf", "story/current/geschichte.pdf")) {
                Copy-Item -LiteralPath $alt -Destination (Join-Path $projekt $relativ) -Force
            }
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot "fixtures/pdf/$NeuePdf") -Destination (Join-Path $projekt "neu.pdf")
            $kopf = @"
import pathlib, shutil, sys
wurzel = pathlib.Path(__file__).resolve().parents[2]
with open(wurzel / 'aufrufe.txt', 'a', encoding='utf-8') as f:
    f.write(' '.join([pathlib.Path(__file__).name] + sys.argv[1:]) + '\n')

"@
            $kopie = if ($OhneDatei) { "" } else { "shutil.copyfile(wurzel / 'neu.pdf', sys.argv[sys.argv.index('--out') + 1])`n" }
            $render = if ($RenderExit -ne 0) { "sys.exit($RenderExit)`n" } else { "print('OK ->', 'x.pdf', '| Seiten:', $Seiten, '|', 'Renderstand: Test')`n" }
            Write-Utf8Datei (Join-Path $projekt "scripts/pdf/render_story_pdf.py") ($kopf + $kopie + $render)
            Write-Utf8Datei (Join-Path $projekt "scripts/pdf/verify_layout.py") ($kopf + "print('Attrappe Layout')`nsys.exit($LayoutExit)`n")
            return $projekt
        }

        function Get-Pruefsummen([string]$Projekt) {
            return @(foreach ($ordner in @("source", "story/current", "assets/js")) {
                Get-ChildItem -LiteralPath (Join-Path $Projekt $ordner) -Recurse -File |
                    ForEach-Object { "$($_.Name)|$((Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash)" }
            }) -join "`n"
        }

        function Get-Aufrufe([string]$Projekt) {
            $pfad = Join-Path $Projekt "aufrufe.txt"
            if (-not (Test-Path -LiteralPath $pfad)) { return @() }
            return @(Get-Content -LiteralPath $pfad -Encoding utf8)
        }

        # Startet mit -PdfErzeugen und verlangt: Abbruch mit Meldung, nichts ersetzt.
        function Assert-AbbruchOhneAenderung([string]$Projekt, [string]$Muster, [string]$Python = $script:PythonPfad, [switch]$OhneVersionspruefung) {
            $vorher = Get-Pruefsummen $Projekt
            $argumente = @("-PageCount", "1", "-PdfErzeugen", "-PdfPython", $Python)
            if ($OhneVersionspruefung) { $argumente += "-OhnePdfVersionspruefung" }
            $ergebnis = Invoke-MiniSkript -Projekt $Projekt -Skript "publish-release.ps1" -Argumente $argumente
            Assert-Fehlschlag $ergebnis $Muster
            if ((Get-Pruefsummen $Projekt) -ne $vorher) { throw "Trotz Abbruch wurden Dateien geändert:`n$($ergebnis.Ausgabe)" }
        }
    }

    BeforeEach {
        # Eigener temporärer Ordner je Test, damit Reste sichtbar sind und nichts liegen bleibt.
        $script:PdfTemp = Join-Path $TestDrive "temp-$([guid]::NewGuid().ToString('N'))"
        New-Item -ItemType Directory -Path $script:PdfTemp | Out-Null
        $env:TEMP = $script:PdfTemp; $env:TMP = $script:PdfTemp; $env:TMPDIR = $script:PdfTemp
        $env:RELINGIT_PDF_PYTHON = $null
    }

    AfterEach {
        foreach ($name in $script:TempVorher.Keys) { [Environment]::SetEnvironmentVariable($name, $script:TempVorher[$name]) }
        $env:RELINGIT_PDF_PYTHON = $script:PdfPythonVorher
    }

    It "rendert ohne den Schalter nicht, auch wenn RELINGIT_PDF_PYTHON gesetzt ist" {
        $projekt = New-PdfProjekt -Name "aus"
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot "fixtures/pdf/deckblatt-v1.02.pdf") -Destination (Join-Path $projekt "source/Die-Fahrt-zum-Kunden.pdf") -Force
        $pdf = Join-Path $projekt "source/Die-Fahrt-zum-Kunden.pdf"
        $vorher = (Get-Item -LiteralPath $pdf).LastWriteTimeUtc
        $env:RELINGIT_PDF_PYTHON = $script:PythonPfad
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-PageCount", "1", "-OhnePdfVersionspruefung")
        Assert-Enthaelt $ergebnis "Aufbewahrung archive/ftp-packages"
        if (@(Get-Aufrufe $projekt).Count -ne 0) { throw "Ohne -PdfErzeugen wurde gerendert." }
        if ((Get-Item -LiteralPath $pdf).LastWriteTimeUtc -ne $vorher) { throw "Ohne -PdfErzeugen wurde die PDF in source geschrieben." }
        if ($ergebnis.Ausgabe -match 'PDF-Erzeugung') { throw "Ohne -PdfErzeugen erscheint eine Meldung zur PDF-Erzeugung:`n$($ergebnis.Ausgabe)" }
    }

    It "ersetzt source und story/current nach bestandenen Prüfungen und räumt den temporären Ordner auf" {
        $projekt = New-PdfProjekt -Name "gut"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" `
            -Argumente @("-PageCount", "1", "-OhnePdfVersionspruefung", "-PdfErzeugen", "-PdfPython", $script:PythonPfad)
        # Der Paketbau bricht im Mini-Projekt später ab (keine MP3), wie in den Tests oben.
        Assert-Enthaelt $ergebnis "OK: source/Die-Fahrt-zum-Kunden\.pdf aus source/fahrt-zum-kunden\.html neu erzeugt, 1 Seiten"
        $soll = (Get-FileHash -LiteralPath (Join-Path $projekt "neu.pdf")).Hash
        foreach ($relativ in @("source/Die-Fahrt-zum-Kunden.pdf", "story/current/geschichte.pdf")) {
            if ((Get-FileHash -LiteralPath (Join-Path $projekt $relativ)).Hash -ne $soll) { throw "$relativ ist nicht die neue PDF.`n$($ergebnis.Ausgabe)" }
        }
        $aufrufe = @(Get-Aufrufe $projekt)
        if ($aufrufe.Count -ne 2 -or $aufrufe[0] -notmatch '^render_story_pdf\.py --source ' -or $aufrufe[1] -notmatch '^verify_layout\.py .*--no-render$') {
            throw "Unerwartete Aufrufe:`n$($aufrufe -join "`n")"
        }
        if ($aufrufe[0] -notlike "*$($script:PdfTemp)*") { throw "Nicht in den temporären Ordner gerendert: $($aufrufe[0])" }
        if (@(Get-ChildItem -LiteralPath $script:PdfTemp -Filter "relingit-pdf-*").Count -ne 0) { throw "Temporärer Ordner blieb nach Erfolg liegen." }
    }

    It "Seitenzahl-Hinweis ohne Abbruch: <Fall>" -TestCases @(
        @{ Fall = "gleiche Fassung, andere Seitenzahl"; Fassung = "1.02"; Seiten = 3; Hinweis = $true }
        @{ Fall = "gleiche Fassung, gleiche Seitenzahl"; Fassung = "1.02"; Seiten = 1; Hinweis = $false }
        @{ Fall = "neue Fassung, andere Seitenzahl"; Fassung = "1.01"; Seiten = 3; Hinweis = $false }
    ) {
        param($Fall, $Fassung, $Seiten, $Hinweis)
        $projekt = New-PdfProjekt -Name "hinweis-$Fassung-$Seiten"
        $appPfad = Join-Path $projekt "assets/js/app.js"
        $app = Get-Content -Raw -LiteralPath $appPfad
        $neu = $app -replace '(fallbackRelease\s*=\s*\{[^}]*?version:\s*")[^"]+("[^}]*?pageCount:\s*)\d+', "`${1}$Fassung`${2}$Seiten"
        if ($neu -notmatch "version:\s*`"$([regex]::Escape($Fassung))`"[^}]*pageCount:\s*$Seiten\b") { throw "Release-Stand in app.js nicht gesetzt." }
        Write-Utf8Datei $appPfad $neu
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" `
            -Argumente @("-PageCount", "1", "-OhnePdfVersionspruefung", "-PdfErzeugen", "-PdfPython", $script:PythonPfad)
        Assert-Enthaelt $ergebnis "neu erzeugt, 1 Seiten"
        if ($Hinweis) { Assert-Enthaelt $ergebnis "HINWEIS: Seitenzahl der Fassung 1\.02 geändert: bisher 3, neu 1" }
        elseif ($ergebnis.Ausgabe -match "HINWEIS: Seitenzahl") { throw "Unerwarteter Hinweis:`n$($ergebnis.Ausgabe)" }
    }

    It "nimmt das Python aus RELINGIT_PDF_PYTHON" {
        $projekt = New-PdfProjekt -Name "umgebung"
        $env:RELINGIT_PDF_PYTHON = Join-Path $TestDrive "gibt-es-nicht/python"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-PageCount", "1", "-PdfErzeugen")
        Assert-Fehlschlag $ergebnis "Unter '.*gibt-es-nicht.*kein lauffähiges Python 3"
    }

    It "bricht ab, wenn das Rendern scheitert (Python-Paket oder Browser fehlt)" {
        $projekt = New-PdfProjekt -Name "renderfehler" -RenderExit 1
        Assert-AbbruchOhneAenderung $projekt "render_story_pdf\.py Exit 1.*nichts installiert"
        if (@(Get-Aufrufe $projekt).Count -ne 1) { throw "Nach dem Renderfehler lief die Layoutprüfung." }
    }

    It "bricht ab, wenn trotz Exit 0 keine PDF entstanden ist" {
        Assert-AbbruchOhneAenderung (New-PdfProjekt -Name "ohne-datei" -OhneDatei) "keine PDF geschrieben"
    }

    It "bricht ab, wenn die Layoutprüfung scheitert (Exit <Code>)" -TestCases @(@{ Code = 1 }, @{ Code = 2 }) {
        param($Code)
        Assert-AbbruchOhneAenderung (New-PdfProjekt -Name "layout$Code" -LayoutExit $Code) "verify_layout\.py Exit $Code"
    }

    It "bricht ab, wenn die gemeldete Seitenzahl nicht zur PDF passt" {
        Assert-AbbruchOhneAenderung (New-PdfProjekt -Name "seiten" -Seiten 2) "Seitenzahl widersprüchlich: render_story_pdf\.py meldet 2, geprüft wurden 1"
    }

    It "bricht ab, wenn die neue PDF eine andere Deckblatt-Version trägt" -Skip:$ohnePdfToText {
        # Alte und neue PDF müssen sich unterscheiden, sonst fiele ein Ersetzen nicht auf.
        Assert-AbbruchOhneAenderung (New-PdfProjekt -Name "version" -NeuePdf "deckblatt-v1.01.pdf" -AltePdf "deckblatt-v1.02.pdf") "PDF passt nicht zur HTML-Quelle"
    }

    It "bricht ab, wenn die Kennungen nicht zur neuen Buchfassung passen" {
        $projekt = New-PdfProjekt -Name "kennungen"
        Write-Utf8Datei (Join-Path $projekt "scripts/web/build_static_pages.py") "import sys`nsys.exit(1)`n"
        Assert-AbbruchOhneAenderung $projekt "Neue Buchfassung passt nicht zu den veröffentlichten Kennungen" -OhneVersionspruefung
    }

    It "läuft mit RELINGIT_PDF_PYTHON und ohne vorhandene PDF in source" {
        $projekt = New-PdfProjekt -Name "ohne-alte-pdf"
        Remove-Item -LiteralPath (Join-Path $projekt "source/Die-Fahrt-zum-Kunden.pdf")
        $env:RELINGIT_PDF_PYTHON = $script:PythonPfad
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-PageCount", "1", "-OhnePdfVersionspruefung", "-PdfErzeugen")
        Assert-Enthaelt $ergebnis "neu erzeugt, 1 Seiten"
    }

    It "ersetzt beide PDFs auch dann, wenn sich der temporäre Ordner nicht löschen lässt" {
        $projekt = New-PdfProjekt -Name "gesperrt"
        # Windows: Ein Prozess hält den Ordner als Arbeitsverzeichnis. Sonst: Ordner ohne Schreibrecht.
        Write-Utf8Datei (Join-Path $projekt "scripts/pdf/verify_layout.py") @'
import os, pathlib, subprocess, sys
ordner = pathlib.Path(sys.argv[sys.argv.index("--pdf") + 1]).parent
pid = 0
if os.name == "nt":
    still = subprocess.DEVNULL
    pid = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(300)"], cwd=ordner, stdin=still, stdout=still, stderr=still).pid
else:
    os.chmod(ordner, 0o500)
(pathlib.Path(__file__).resolve().parents[2] / "sperre.txt").write_text(str(pid), encoding="utf-8")
'@
        try {
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" `
                -Argumente @("-PageCount", "1", "-OhnePdfVersionspruefung", "-PdfErzeugen", "-PdfPython", $script:PythonPfad)
        } finally {
            $sperre = [int](Get-Content -Raw -LiteralPath (Join-Path $projekt "sperre.txt"))
            if ($sperre -gt 0) { Stop-Process -Id $sperre -Force; Wait-Process -Id $sperre -Timeout 10 -ErrorAction SilentlyContinue }
            else { Get-ChildItem -LiteralPath $script:PdfTemp -Filter "relingit-pdf-*" | ForEach-Object { & chmod 700 $_.FullName } }
        }
        Assert-Enthaelt $ergebnis "Temporärer Ordner blieb liegen"
        $soll = (Get-FileHash -LiteralPath (Join-Path $projekt "neu.pdf")).Hash
        foreach ($relativ in @("source/Die-Fahrt-zum-Kunden.pdf", "story/current/geschichte.pdf")) {
            if ((Get-FileHash -LiteralPath (Join-Path $projekt $relativ)).Hash -ne $soll) { throw "$relativ ist nicht die neue PDF.`n$($ergebnis.Ausgabe)" }
        }
    }

    It "meldet ein fehlendes oder falsches Python, ohne zu rendern" {
        $projekt = New-PdfProjekt -Name "python"
        Assert-AbbruchOhneAenderung $projekt "kein lauffähiges Python 3.*nichts installiert" -Python (Join-Path $TestDrive "kein-venv/python")
        Assert-AbbruchOhneAenderung $projekt "kein lauffähiges Python 3.*nichts installiert" -Python (Get-PwshPfad)
        if (@(Get-Aufrufe $projekt).Count -ne 0) { throw "Trotz fehlendem Python wurde gerendert." }
    }

    It "lehnt -PdfPython ohne -PdfErzeugen ab" {
        $projekt = New-PdfProjekt -Name "nur-python"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-PageCount", "1", "-PdfPython", $script:PythonPfad)
        Assert-Fehlschlag $ergebnis "-PdfPython wirkt nur zusammen mit -PdfErzeugen"
    }

    It "bleibt mit -NurPruefen rein lesend, auch zusammen mit -PdfErzeugen" {
        $projekt = New-PdfProjekt -Name "nur-pruefen"
        Write-Utf8Datei (Join-Path $projekt "scripts/live-pruefen.ps1") "Write-Host 'Attrappe Live-Prüfung'`nexit 7`n"
        $vorher = Get-Pruefsummen $projekt
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" `
            -Argumente @("-NurPruefen", "-PdfErzeugen", "-PdfPython", $script:PythonPfad)
        # Exit-Code: pwsh -Command meldet das exit des Skripts als Fehlschlag weiter.
        Assert-Fehlschlag $ergebnis "Attrappe Live-Prüfung"
        if (@(Get-Aufrufe $projekt).Count -ne 0) { throw "-NurPruefen hat gerendert." }
        if ((Get-Pruefsummen $projekt) -ne $vorher) { throw "-NurPruefen hat Dateien geändert." }
        if (@(Get-ChildItem -LiteralPath $script:PdfTemp -Filter "relingit-pdf-*").Count -ne 0) { throw "-NurPruefen hat einen temporären Ordner angelegt." }
    }
}

# Aufbewahrungsregel für archive/ftp-packages (R49). Die beiden Funktionen
# werden per AST aus publish-release.ps1 gelesen, ohne das Skript zu starten.
# Alle Ordner liegen im TestDrive; das echte Archiv wird nie berührt.
Describe "publish-release.ps1: Aufbewahrung archive/ftp-packages" {
    BeforeAll {
        $skriptPfad = Join-Path (Split-Path -Parent $PSScriptRoot) "scripts/publish-release.ps1"
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($skriptPfad, [ref]$null, [ref]$null)
        foreach ($name in @("Get-FtpPaketAufbewahrung", "Write-FtpPaketAufbewahrung")) {
            $funktion = $ast.Find({ param($k)
                $k -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $k.Name -eq $name }, $true)
            if (-not $funktion) { throw "Funktion $name fehlt in publish-release.ps1." }
            . ([scriptblock]::Create($funktion.Extent.Text))
        }

        # Legt Paketordner an. Das Änderungsdatum wird absichtlich gegenläufig
        # zum Zeitstempel im Namen gesetzt, damit eine Sortierung nach
        # Änderungsdatum auffallen würde.
        function New-Archiv([string]$Ziel, [string[]]$Namen, [string[]]$Geschuetzt = @()) {
            New-Item -ItemType Directory -Path $Ziel -Force | Out-Null
            $i = 0
            foreach ($name in $Namen) {
                $ordner = Join-Path $Ziel $name
                New-Item -ItemType Directory -Path $ordner -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $ordner "UPLOAD-MANIFEST.txt") -Value "Testpaket $name"
                if ($Geschuetzt -contains $name) {
                    Set-Content -LiteralPath (Join-Path $ordner "GESCHUETZT.txt") -Value "Testgrund"
                }
                (Get-Item -LiteralPath $ordner).LastWriteTime = [datetime]'2020-01-01' + [timespan]::FromDays($i)
                $i++
            }
        }

        function Get-Inventur([string]$Ziel) {
            return @(Get-ChildItem -LiteralPath $Ziel -Recurse -Force | ForEach-Object {
                "$($_.FullName.Substring($Ziel.Length))|$($_.LastWriteTimeUtc.Ticks)"
            } | Sort-Object) -join "`n"
        }

        function Assert-Namen($Ist, [string[]]$Soll, [string]$Was) {
            $istText = @($Ist | ForEach-Object Name) -join ','
            $sollText = $Soll -join ','
            if ($istText -ne $sollText) { throw "${Was}: erwartet '$sollText', erhalten '$istText'." }
        }
    }

    It "meldet nur Pakete älter als die letzten drei, sortiert nach dem Namen, nicht nach dem Änderungsdatum" {
        $archiv = Join-Path $TestDrive "fuenf"
        # Absichtlich ungeordnet angelegt; das neueste bekommt das älteste Änderungsdatum.
        New-Archiv $archiv @("20260905-195306-580", "20260904-070529-752", "20260905-192045-642",
            "20261109-101500-001", "20260905-192135-924")
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        Assert-Namen $erg.Behalten @("20261109-101500-001", "20260905-195306-580", "20260905-192135-924") "Behalten"
        Assert-Namen $erg.Melden @("20260905-192045-642", "20260904-070529-752") "Melden"
        if ($erg.OrdnerFehlt) { throw "OrdnerFehlt darf nicht gesetzt sein." }
    }

    It "meldet ein geschütztes Paket (GESCHUETZT.txt) nie, auch wenn es älter ist" {
        $archiv = Join-Path $TestDrive "geschuetzt"
        New-Archiv $archiv @("20260904-070529-752", "20260905-192045-642", "20260905-193924-327",
            "20260905-195306-580", "20261109-101500-001", "20261110-080000-000") -Geschuetzt @("20260905-193924-327")
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        Assert-Namen $erg.Melden @("20260905-192045-642", "20260904-070529-752") "Melden"
        Assert-Namen $erg.Geschuetzt @("20260905-193924-327") "Geschützt"
        $text = (Write-FtpPaketAufbewahrung $erg 6>&1 | ForEach-Object { "$_" }) -join "`n"
        if ($text -notmatch 'Geschützt, nicht gemeldet: 20260905-193924-327') { throw "Hinweis auf geschütztes Paket fehlt:`n$text" }
        $gemeldet = ($text -split "`n" | Where-Object { $_ -match '^\s+\d{8}-' }) -join ','
        if ($gemeldet -match '20260905-193924-327') { throw "Geschütztes Paket wurde gemeldet:`n$text" }
    }

    It "zählt geschützte Pakete bei den letzten drei mit (Entscheidung Bernd 10.11.2026)" {
        $archiv = Join-Path $TestDrive "geschuetzt-zaehlt"
        # Die beiden neuesten sind geschützt; behalten werden trotzdem nur drei insgesamt.
        New-Archiv $archiv @("20261101-000000-000", "20261102-000000-000", "20261103-000000-000",
            "20261104-000000-000", "20261105-000000-000") -Geschuetzt @("20261105-000000-000", "20261104-000000-000")
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        Assert-Namen $erg.Behalten @("20261105-000000-000", "20261104-000000-000", "20261103-000000-000") "Behalten"
        Assert-Namen $erg.Melden @("20261102-000000-000", "20261101-000000-000") "Melden"
        if (@($erg.Geschuetzt).Count -ne 0) { throw "Geschützte Pakete unter den letzten drei dürfen nicht als ältere geschützte Pakete erscheinen." }
    }

    It "verändert das Archiv nicht (kein Löschen, kein Verschieben, keine neue Datei)" {
        $archiv = Join-Path $TestDrive "unveraendert"
        New-Archiv $archiv @("20260901-000000-000", "20260902-000000-000", "20260903-000000-000",
            "20260904-000000-000", "20260905-000000-000") -Geschuetzt @("20260901-000000-000")
        $vorher = Get-Inventur $archiv
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        Write-FtpPaketAufbewahrung $erg 6>&1 | Out-Null
        $nachher = Get-Inventur $archiv
        if ($nachher -ne $vorher) { throw "Archiv wurde verändert.`nVorher:`n$vorher`nNachher:`n$nachher" }
    }

    It "meldet nichts bei drei oder weniger Paketen und ignoriert fremde Namen und Dateien" {
        $archiv = Join-Path $TestDrive "wenige"
        New-Archiv $archiv @("20260905-195306-580", "20260905-193924-327", "notizen", "20261399-000000-000")
        Set-Content -LiteralPath (Join-Path $archiv "lose-datei.txt") -Value "keine Paketdatei"
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        if (@($erg.Melden).Count -ne 0) { throw "Bei zwei Paketen darf nichts gemeldet werden." }
        Assert-Namen $erg.Pakete @("20260905-195306-580", "20260905-193924-327") "Pakete"
        if ((@($erg.Unbekannt) -join ',') -ne "20261399-000000-000,notizen") { throw "Unbekannte Ordner: $(@($erg.Unbekannt) -join ',')" }
        $text = (Write-FtpPaketAufbewahrung $erg 6>&1 | ForEach-Object { "$_" }) -join "`n"
        if ($text -notmatch 'Keine Pakete älter als die letzten 3 zu melden') { throw "Meldung fehlt:`n$text" }
    }

    It "leerer Ordner: kein Fehler, nichts zu melden" {
        $archiv = Join-Path $TestDrive "leer"
        New-Item -ItemType Directory -Path $archiv -Force | Out-Null
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        if (@($erg.Pakete).Count -ne 0 -or @($erg.Melden).Count -ne 0 -or $erg.OrdnerFehlt) { throw "Leerer Ordner falsch bewertet." }
    }

    It "fehlender Ordner archive/ftp-packages: kein Fehler, kein Ordner wird angelegt" {
        $archiv = Join-Path $TestDrive "gibt-es-nicht/archive/ftp-packages"
        $erg = Get-FtpPaketAufbewahrung -ArchivOrdner $archiv
        if (-not $erg.OrdnerFehlt) { throw "OrdnerFehlt muss gesetzt sein." }
        $text = (Write-FtpPaketAufbewahrung $erg 6>&1 | ForEach-Object { "$_" }) -join "`n"
        if ($text -notmatch 'Ordner fehlt, nichts zu melden') { throw "Meldung fehlt:`n$text" }
        if (Test-Path -LiteralPath (Join-Path $TestDrive "gibt-es-nicht")) { throw "Es wurde ein Ordner angelegt." }
    }
}
