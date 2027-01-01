# Pester-Tests für scripts/build-upload.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Die Tests bauen nur im temporären Mini-Projekt (output/ftp dort). Kein Upload.

Describe "build-upload.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "build-upload"
    }

    It "bricht ohne -OhneAudio ab, wenn die MP3 fehlen" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-fehlt"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1"
        Assert-Fehlschlag $ergebnis "Paket abgebrochen, Dateien fehlen: assets/audio/v1-43-01-ki-praxis-statt-hype\.mp3"
        if (Test-Path -LiteralPath (Join-Path $projekt "output/ftp")) { throw "Trotz Abbruch wurde output/ftp angelegt." }
    }

    It "baut mit -OhneAudio ein Paket ohne MP3 in ZIP und Manifest" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-ohne"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1" -Argumente @("-OhneAudio")
        Assert-Erfolg $ergebnis "OK: geprüftes Upload-Paket erstellt: .*-ohne-audio\.zip"
        Assert-Enthaelt $ergebnis "Hinweis: Paket ohne Podcast-MP3"

        $zip = @(Get-ChildItem -LiteralPath (Join-Path $projekt "output/ftp") -Filter "*-ohne-audio.zip")
        if ($zip.Count -ne 1) { throw "Erwartet: genau ein ZIP mit Zusatz -ohne-audio, gefunden: $($zip.Count)." }
        $eintraege = Get-ZipEintraege $zip[0].FullName
        $mp3 = @($eintraege | Where-Object { $_ -like "*.mp3" })
        if ($mp3.Count -gt 0) { throw "ZIP enthält MP3: $($mp3 -join ', ')" }
        if ("assets/img/reling-it-podcast-cover.png" -notin $eintraege) { throw "ZIP enthält das Podcast-Cover nicht." }
        if ("index.html" -notin $eintraege) { throw "ZIP enthält index.html nicht." }

        $manifest = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $zip[0].FullName.Replace('.zip', '') "UPLOAD-MANIFEST.txt")
        if ($manifest -match '\.mp3') { throw "Manifest nennt MP3:`n$manifest" }
        if ($manifest -notmatch 'Ohne Audio:') { throw "Manifest ohne Hinweis 'Ohne Audio:'.`n$manifest" }
    }

    It "bricht ab, wenn eine MP3 nicht zu assets/audio/SHA256SUMS.txt passt" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-hash"
        New-PodcastMp3 -Projekt $projekt
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1"
        # Die Ersatz-MP3 sind kleiner als die echten: schon ci-check.ps1 meldet die Größe.
        Assert-Fehlschlag $ergebnis "Podcast-Größe weicht von assets/audio/SHA256SUMS\.txt ab"
        if (Test-Path -LiteralPath (Join-Path $projekt "output/ftp")) { throw "Trotz Abbruch wurde output/ftp angelegt." }
    }

    It "bricht ab, wenn bei passender Größe die Prüfsumme abweicht" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-summe"
        New-PodcastMp3 -Projekt $projekt -PruefsummenAnpassen
        # Inhalt gleich lang ändern: Größe stimmt weiter, Prüfsumme nicht.
        $pfad = Join-Path $projekt "assets/audio/v1-43-03-gruene-haken.mp3"
        $bytes = [System.IO.File]::ReadAllBytes($pfad)
        $bytes[$bytes.Length - 2] = [byte](($bytes[$bytes.Length - 2] + 1) % 256)
        [System.IO.File]::WriteAllBytes($pfad, $bytes)
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1"
        Assert-Fehlschlag $ergebnis "Podcast-Dateien passen nicht zu assets/audio/SHA256SUMS\.txt: assets/audio/v1-43-03-gruene-haken\.mp3 \(Prüfsumme weicht ab\)"
        if (Test-Path -LiteralPath (Join-Path $projekt "output/ftp")) { throw "Trotz Abbruch wurde output/ftp angelegt." }
    }

    It "baut mit passenden MP3 ein vollständiges Paket (Gegenprobe)" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-voll"
        New-PodcastMp3 -Projekt $projekt -PruefsummenAnpassen
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1"
        Assert-Erfolg $ergebnis "OK: 3 Podcast-MP3 entsprechen assets/audio/SHA256SUMS\.txt\."
        $zip = @(Get-ChildItem -LiteralPath (Join-Path $projekt "output/ftp") -Filter "*.zip")
        $mp3 = @(Get-ZipEintraege $zip[0].FullName | Where-Object { $_ -like "assets/audio/*.mp3" })
        if ($mp3.Count -ne 3) { throw "Erwartet: 3 MP3 im ZIP, gefunden: $($mp3.Count)." }
    }
}

Describe "Paketbau bei einer Arbeitsfassung" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "arbeitsfassung"

        # Ersetzt eine Stelle der Mini-Geschichte in source und story/current.
        function Edit-Geschichte([string]$Projekt, [string]$Alt, [string]$Neu, [string[]]$Dateien = @("source/fahrt-zum-kunden.html", "story/current/fahrt-zum-kunden.html")) {
            foreach ($relativ in $Dateien) {
                $pfad = Join-Path $Projekt $relativ
                $text = [System.IO.File]::ReadAllText($pfad)
                if (-not $text.Contains($Alt)) { throw "Teststelle fehlt: $Alt" }
                Write-Utf8Datei $pfad ($text.Replace($Alt, $Neu))
            }
        }
    }

    It "bricht ohne Schalter ab und nennt die Fundstelle: <Fall>" -TestCases @(
        @{ Fall = "Deckblatt"; Kennung = "deckblatt"; Alt = "<span>07.11.2026</span>"; Neu = "<span>07.11.2026</span>`n<span>Arbeitsfassung, nicht veröffentlicht</span>"; Ort = "Deckblatt" },
        @{ Fall = "Kasten Neu in"; Kennung = "neu"; Alt = "</span>Testfassung."; Neu = "</span>Arbeitsfassung: neue Kapitel."; Ort = "Deckblatt, Kasten" },
        @{ Fall = "aktuelle Zeile der Historie"; Kennung = "historie"; Alt = "<td>Zweite Testfassung</td>"; Neu = "<td>Arbeitsfassung, nicht veröffentlicht.</td>"; Ort = "Versionshistorie, Zeile 1\.02" },
        @{ Fall = "Vermerk mitten in der aktuellen Zeile"; Kennung = "mitten"; Alt = "<td>Zweite Testfassung</td>"; Neu = "<td>Zweite Testfassung (Arbeitsfassung, nicht veröffentlicht).</td>"; Ort = "Versionshistorie, Zeile 1\.02" },
        @{ Fall = "Vermerk in Klammern am Ende"; Kennung = "klammer"; Alt = "<td>Zweite Testfassung</td>"; Neu = "<td>Zweite Testfassung (Arbeitsfassung).</td>"; Ort = "Versionshistorie, Zeile 1\.02" },
        @{ Fall = "andere Wortstellung"; Kennung = "stellung"; Alt = "<td>Zweite Testfassung</td>"; Neu = "<td>Nicht veröffentlichte Arbeitsfassung.</td>"; Ort = "Versionshistorie, Zeile 1\.02" },
        @{ Fall = "Deckblatt außerhalb von cover-meta, mit Trennstelle"; Kennung = "trennstelle"; Alt = "</div></section>"; Neu = "</div><p>Arbeits&shy;fassung</p></section>"; Ort = "Deckblatt" },
        @{ Fall = "Historie mit Auszeichnung und Entities"; Kennung = "auszeichnung"; Alt = "<td>Zweite Testfassung</td>"; Neu = "<td class=`"x`">Neu. <strong>Arbeitsfassung</strong>, nicht&nbsp;ver&ouml;ffentlicht.</td>"; Ort = "Versionshistorie, Zeile 1\.02" }
    ) {
        param($Fall, $Kennung, $Alt, $Neu, $Ort)
        $projekt = New-MiniProjekt -Ziel "$script:Basis-$Kennung"
        Edit-Geschichte $projekt $Alt $Neu
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1" -Argumente @("-OhneAudio")
        Assert-Fehlschlag $ergebnis "Paket abgebrochen, das Buch ist noch eine Arbeitsfassung: story/current/fahrt-zum-kunden\.html:\d+ \($Ort"
        if (Test-Path -LiteralPath (Join-Path $projekt "output/ftp")) { throw "Trotz Abbruch wurde output/ftp angelegt." }
    }

    It "baut mit -ArbeitsfassungErlaubt ein gekennzeichnetes Probepaket und warnt" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-schalter"
        Edit-Geschichte $projekt "<span>07.11.2026</span>" "<span>07.11.2026</span><span>Arbeitsfassung, nicht veröffentlicht</span>"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1" -Argumente @("-OhneAudio", "-ArbeitsfassungErlaubt")
        Assert-Erfolg $ergebnis "PROBEPAKET, NICHT HOCHLADEN"
        $zip = @(Get-ChildItem -LiteralPath (Join-Path $projekt "output/ftp") -Filter "*-arbeitsfassung-ohne-audio.zip")
        if ($zip.Count -ne 1) { throw "Erwartet: genau ein ZIP mit Zusatz -arbeitsfassung-ohne-audio, gefunden: $($zip.Count)." }
        $manifest = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $zip[0].FullName.Replace('.zip', '') "UPLOAD-MANIFEST.txt")
        if ($manifest -notmatch '(?m)^Arbeitsfassung: Probepaket, nicht hochladen') { throw "Manifest ohne Hinweis 'Arbeitsfassung:'.`n$manifest" }
        $pruefung = (& (Get-PwshPfad) -NoProfile -File (Join-Path $script:RepoRoot "scripts/pruefe-paket.ps1") $zip[0].FullName) -join "`n"
        if ($LASTEXITCODE -ne 0) { throw "pruefe-paket.ps1 lehnt das Probepaket ab (Exit $LASTEXITCODE)." }
        if ($pruefung -notmatch 'nicht hochladen') { throw "pruefe-paket.ps1 nennt das Probepaket nicht.`n$pruefung" }
    }

    It "kennzeichnet eine endgültige Fassung auch mit dem Schalter nicht" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-endgueltig"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1" -Argumente @("-OhneAudio", "-ArbeitsfassungErlaubt")
        Assert-Erfolg $ergebnis "OK: geprüftes Upload-Paket erstellt"
        if ($ergebnis.Ausgabe -match 'PROBEPAKET|-arbeitsfassung') { throw "Endgültige Fassung als Probepaket gekennzeichnet:`n$($ergebnis.Ausgabe)" }
    }

    It "löst bei dem Wort an harmloser Stelle nicht aus (Buchtext, Erwähnung in der Historie, ältere Zeile, Kommentar)" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-harmlos"
        Edit-Geschichte $projekt '<h2 id="kap-eins">Kapitel eins</h2>' '<h2 id="kap-eins">Kapitel eins</h2><p>Nora druckt die Arbeitsfassung aus.</p>'
        # Wortlaut wie in den veröffentlichten Zeilen zu v1.43 und v1.41.
        Edit-Geschichte $projekt "<td>Zweite Testfassung</td>" "<td>Zweite Testfassung; Vermerk &bdquo;Arbeitsfassung&ldquo; für die Veröffentlichung entfernt, vorher &bdquo;Arbeitsfassung, nicht veröffentlicht&ldquo;.</td>"
        Edit-Geschichte $projekt "<td>Erste Testfassung</td>" "<td>Arbeitsfassung, nicht veröffentlicht.</td>"
        Edit-Geschichte $projekt "<span>07.11.2026</span>" "<span>07.11.2026</span><!-- vorher: Arbeitsfassung -->"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1" -Argumente @("-OhneAudio")
        Assert-Erfolg $ergebnis "OK: geprüftes Upload-Paket erstellt"
    }

    It "publish-release.ps1 bricht ab, bevor story/current ersetzt wird, und baut mit dem Schalter" -Skip:(-not (Get-Command pdftotext -ErrorAction SilentlyContinue)) {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-publish"
        Edit-Geschichte $projekt "<span>07.11.2026</span>" "<span>07.11.2026</span><span>Arbeitsfassung, nicht veröffentlicht</span>" @("source/fahrt-zum-kunden.html")
        $story = Join-Path $projekt "story/current/fahrt-zum-kunden.html"
        $vorher = (Get-FileHash -LiteralPath $story).Hash
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-OhneAudio")
        Assert-Fehlschlag $ergebnis "das Buch ist noch eine Arbeitsfassung: source/fahrt-zum-kunden\.html:\d+ \(Deckblatt"
        if ((Get-FileHash -LiteralPath $story).Hash -ne $vorher) { throw "story/current wurde trotz Abbruch ersetzt." }

        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "publish-release.ps1" -Argumente @("-OhneAudio", "-ArbeitsfassungErlaubt")
        Assert-Enthaelt $ergebnis "PROBEPAKET, NICHT HOCHLADEN"
        Assert-Enthaelt $ergebnis "OK: geprüftes Upload-Paket erstellt: .*-arbeitsfassung-ohne-audio\.zip"
        Assert-Enthaelt $ergebnis "PROBELAUF, nichts davon ausführen"
    }

    It "erkennt eine nicht neu erzeugte PDF mit dem Vermerk: <Skript>" -Skip:(-not (Get-Command pdftotext -ErrorAction SilentlyContinue)) -TestCases @(
        @{ Skript = "publish-release.ps1"; Pdf = "source/Die-Fahrt-zum-Kunden.pdf" },
        @{ Skript = "build-upload.ps1"; Pdf = "story/current/geschichte.pdf" }
    ) {
        param($Skript, $Pdf)
        $projekt = New-MiniProjekt -Ziel "$script:Basis-pdf-$($Skript.Split('-')[0])"
        $story = Join-Path $projekt "story/current/geschichte.pdf"
        $vorher = (Get-FileHash -LiteralPath $story).Hash
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot "fixtures/pdf/deckblatt-v1.02-arbeitsfassung.pdf") -Destination (Join-Path $projekt $Pdf) -Force
        # ci-check.ps1 verlangt dieselbe PDF in source und story/current.
        if ($Skript -eq "build-upload.ps1") { Copy-Item -LiteralPath $story -Destination (Join-Path $projekt "source/Die-Fahrt-zum-Kunden.pdf") -Force }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript $Skript -Argumente @("-OhneAudio")
        Assert-Fehlschlag $ergebnis "das Buch ist noch eine Arbeitsfassung: $([regex]::Escape($Pdf)), Seite 1"
        if ($Skript -eq "publish-release.ps1" -and (Get-FileHash -LiteralPath $story).Hash -ne $vorher) { throw "story/current wurde trotz Abbruch ersetzt." }

        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript $Skript -Argumente @("-OhneAudio", "-ArbeitsfassungErlaubt")
        Assert-Enthaelt $ergebnis "OK: geprüftes Upload-Paket erstellt: .*-arbeitsfassung-ohne-audio\.zip"
    }

    It "vermerkt im Manifest, wenn das Deckblatt der PDF nicht lesbar ist" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-unlesbar"
        foreach ($relativ in @("source/Die-Fahrt-zum-Kunden.pdf", "story/current/geschichte.pdf")) { Write-Utf8Datei (Join-Path $projekt $relativ) "%PDF-1.4 unlesbar`n" }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "build-upload.ps1" -Argumente @("-OhneAudio")
        Assert-Erfolg $ergebnis "PDF-Deckblatt nicht geprüft: Tor G6 bleibt damit offen"
        $manifest = Get-ChildItem -LiteralPath (Join-Path $projekt "output/ftp") -Recurse -Filter "UPLOAD-MANIFEST.txt" | Get-Content -Raw -Encoding utf8
        if ($manifest -notmatch '(?m)^PDF-Deckblatt: nicht lesbar') { throw "Manifest ohne Hinweis 'PDF-Deckblatt:'.`n$manifest" }
    }
}

Describe "ci-check.ps1 (Podcast-Prüfsummen)" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "ci-podcast"
    }

    It "meldet eine fehlende Größenangabe in assets/audio/SHA256SUMS.txt" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-groesse"
        $summen = Join-Path $projekt "assets/audio/SHA256SUMS.txt"
        $zeilen = @(Get-Content -LiteralPath $summen -Encoding utf8 | Where-Object { $_ -notmatch 'groesse \d+ v1-43-03-gruene-haken\.mp3' })
        Write-Utf8Datei $summen ($zeilen -join "`n")
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Größe \(# groesse <Byte> <Datei>\) fehlt für v1-43-03-gruene-haken\.mp3"
    }

    It "meldet ein fehlendes Podcast-Cover" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-cover"
        Remove-Item -LiteralPath (Join-Path $projekt "assets/img/reling-it-podcast-cover.png")
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast-Cover fehlt im Repository: assets/img/reling-it-podcast-cover\.png"
    }
}

Describe "ci-check.ps1 (Podcast-Abschnitt der Startseite)" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "ci-abschnitt"

        # Baut aus assets/audio/SHA256SUMS.txt des Mini-Projekts einen
        # Abschnitt #podcast wie in index.html (eine Karte je MP3) und hängt
        # ihn vor </body> ein. -Aendern bekommt den fertigen HTML-Text.
        function Add-PodcastAbschnitt {
            param([Parameter(Mandatory)][string]$Projekt, [scriptblock]$Aendern)
            $deDe = [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
            $karten = foreach ($zeile in (Get-Content -LiteralPath (Join-Path $Projekt "assets/audio/SHA256SUMS.txt") -Encoding utf8)) {
                $treffer = [regex]::Match($zeile, '^#\s*groesse\s+(?<bytes>\d+)\s+(?<name>\S+)\s*$')
                if (-not $treffer.Success) { continue }
                $name = $treffer.Groups['name'].Value
                $mb = ([math]::Round([long]$treffer.Groups['bytes'].Value / 1e6, 1, [System.MidpointRounding]::AwayFromZero)).ToString('0.0', $deDe)
                "<article class=`"audio-card`"><div><strong>Titel</strong><span>12 Minuten 05 Sekunden</span></div><audio controls><source src=`"assets/audio/$name`" type=`"audio/mpeg`"></audio><div class=`"audio-links`"><a class=`"text-link`" href=`"assets/audio/$name`" download>Folge herunterladen</a><span>MP3 · $mb MB</span></div></article>"
            }
            $html = "<section class=`"podcast`" id=`"podcast`"><figcaption>Podcast-Reihe · $(@($karten).Count) Folgen</figcaption>$($karten -join "`n")<p class=`"source-note`">Mit <span lang=`"en`">Google Gemini Notebook</span> (früher NotebookLM) erstellt, KI-generiert.</p></section>"
            if ($Aendern) { $html = & $Aendern $html }
            $indexPfad = Join-Path $Projekt "index.html"
            $text = [System.IO.File]::ReadAllText($indexPfad).Replace("</body>", "$html`n</body>")
            [System.IO.File]::WriteAllText($indexPfad, $text, (New-Object System.Text.UTF8Encoding($false)))
        }
    }

    It "läuft mit einem passenden Abschnitt ohne Befund durch (Gegenprobe)" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-ok"
        Add-PodcastAbschnitt -Projekt $projekt
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Erfolg $ergebnis "OK: \d+ HTML-Dateien"
    }

    It "meldet eine verlinkte MP3 einer früheren Reihe" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-alt"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) $h + '<a href="assets/audio/roman-als-ki-blaupause.mp3">alt</a>' }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "verweist auf eine MP3, die nicht zur aktuellen Reihe gehört: assets/audio/roman-als-ki-blaupause\.mp3"
    }

    It "meldet eine fehlende Karte" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-karte"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) ([regex]'(?s)<article class="audio-card">.*?</article>').Replace($h, '', 1) }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast-Abschnitt hat 2 Karte\(n\), SHA256SUMS\.txt nennt 3 MP3"
    }

    It "meldet eine Größe, die nicht zu SHA256SUMS.txt passt" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-mb"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) ([regex]'MP3 · [\d,]+ MB').Replace($h, 'MP3 · 99,9 MB', 1) }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast-Karte v1-43-01-ki-praxis-statt-hype\.mp3: Größe muss 'MP3 · [\d,]+ MB' lauten"
    }

    It "meldet eine fehlende Dauer" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-dauer"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) ([regex]'12 Minuten 05 Sekunden').Replace($h, 'bald', 1) }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast-Karte v1-43-01-ki-praxis-statt-hype\.mp3: Dauer im Format"
    }

    It "meldet einen Download-Link auf eine andere Datei" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-download"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) ([regex]'href="assets/audio/v1-43-01-ki-praxis-statt-hype\.mp3" download').Replace($h, 'href="assets/audio/v1-43-02-vergessener-klick.mp3" download', 1) }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast-Karte v1-43-01-ki-praxis-statt-hype\.mp3: Download-Link fehlt"
    }

    It "meldet eine falsche Folgenzahl in der Bildunterschrift" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-folgen"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) $h.Replace('Podcast-Reihe · 3 Folgen', 'Podcast-Reihe · 4 Folgen') }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Bildunterschrift nennt 4 Folgen, SHA256SUMS\.txt 3"
    }

    It "meldet den alten Namen NotebookLM ohne den Zusatz 'früher'" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-altername"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) $h + '<p>Audio-Synthese via Google NotebookLM</p>' }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "index\.html nennt den alten Namen NotebookLM ohne den Zusatz 'früher'"
    }

    It "verlangt die Quellenangabe mit dem neuen Namen" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-quelle"
        $indexPfad = Join-Path $projekt "index.html"
        $html = [System.IO.File]::ReadAllText($indexPfad)
        Write-Utf8Datei $indexPfad ($html.Replace('Google Gemini Notebook (früher NotebookLM)', 'Google NotebookLM'))
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast enthält keine sichtbare Quellenangabe 'Google Gemini Notebook \(früher NotebookLM\)'"
    }

    It "verlangt die Quellenangabe am Podcast, auch wenn der Name an anderer Stelle steht: <Fall>" -TestCases @(
        @{ Fall = "Angabe fehlt"; Kennung = "ohne"; Neu = '' },
        @{ Fall = "Angabe ohne KI-generiert"; Kennung = "ki"; Neu = '<p class="source-note">Mit Google Gemini Notebook (früher NotebookLM) erstellt.</p>' },
        @{ Fall = "Angabe auskommentiert"; Kennung = "kommentar"; Neu = '<!-- <p class="source-note">Mit Google Gemini Notebook (früher NotebookLM) erstellt, KI-generiert.</p> -->' }
    ) {
        param($Fall, $Kennung, $Neu)
        $projekt = New-MiniProjekt -Ziel "$script:Basis-ort-$Kennung"
        # Die Startseite nennt Name und „KI-generiert“ weiter außerhalb des Abschnitts.
        $script:NeueAngabe = $Neu
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) [regex]::Replace($h, '<p class="source-note">.*?</p>', $script:NeueAngabe) }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Podcast enthält keine sichtbare Quellenangabe"
    }

    It "meldet den Begriff 'Digitalgeschichte' aus der Vorlage des Podcast-Werkzeugs" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-digital"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) $h + '<p>Eine Digitalgeschichte</p>' }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "index\.html enthält den Begriff 'Digitalgeschichte'"
    }

    It "meldet einen nicht ersetzten Platzhalter" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-platzhalter"
        Add-PodcastAbschnitt -Projekt $projekt -Aendern { param($h) $h.Replace('12 Minuten 05 Sekunden', '{{DAUER_1}}') }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Platzhalter in index\.html noch nicht ersetzt: \{\{DAUER_1\}\}"
    }
}
