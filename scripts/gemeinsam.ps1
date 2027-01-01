# Gemeinsame Funktionen für ci-check.ps1, publish-release.ps1, build-upload.ps1
# und vorschau.ps1. Wird per Dot-Sourcing geladen und führt selbst nichts aus.

# Findet ein lauffähiges Python 3 (python3, python oder py -3). Gibt Befehl und
# Vorab-Argumente zurück oder $null. Der Windows-Store-Platzhalter "python"
# fällt dabei heraus, weil er --version nicht erfolgreich beantwortet.
function Get-Python3Aufruf {
    foreach ($kandidat in @(@("python3"), @("python"), @("py", "-3"))) {
        $befehl = Get-Command $kandidat[0] -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $befehl) { continue }
        $vorab = @($kandidat | Select-Object -Skip 1)
        $ausgabe = & $befehl.Source @vorab --version 2>&1
        if ($LASTEXITCODE -eq 0 -and "$ausgabe" -match 'Python 3\.') { return @{ Befehl = $befehl.Source; Vorab = $vorab } }
    }
    return $null
}

# Sucht den Vermerk „Arbeitsfassung“ dort, wo er den Stand des Buchs angibt: auf
# dem Deckblatt (div.cover-meta, p.cover-whatsnew) und in der letzten Zeile der
# Versionshistorie. Buchtext, ältere Zeilen und HTML-Kommentare zählen nicht. In
# der Historie zählt nur der Vermerk selbst (am Anfang des Eintrags oder als
# „Arbeitsfassung, nicht veröffentlicht“), nicht eine Erwähnung wie in der Zeile
# zu v1.43: „Vermerk ‚Arbeitsfassung‘ für die Veröffentlichung entfernt“.
# Gibt je Treffer Zeile und Ort zurück. Einzige Regel für build-upload.ps1 und
# publish-release.ps1; ci-check.ps1 prüft sie bewusst nicht, damit Arbeitsstände
# prüfbar bleiben.
function Get-ArbeitsfassungFundstellen {
    param([Parameter(Mandatory)][string]$Pfad)
    $html = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $Pfad).ProviderPath)
    # Kommentare gleich lang leeren, damit die Zeilennummern stimmen.
    $html = [regex]::Replace($html, '(?s)<!--.*?-->', { param($m) $m.Value -replace '[^\r\n]', ' ' })
    $wortMuster = '(?i)\bArbeitsfassung\b'
    $stellen = @()
    foreach ($bereich in @(
        @{ Ort = "Deckblatt"; Muster = '(?s)<div\s+class="cover-meta">.*?</div>' },
        @{ Ort = "Deckblatt, Kasten Neu in"; Muster = '(?s)<p\s+class="cover-whatsnew">.*?</p>' }
    )) {
        foreach ($treffer in [regex]::Matches($html, $bereich.Muster)) { $stellen += @{ Ort = $bereich.Ort; Start = $treffer.Index; Text = $treffer.Value; Muster = $wortMuster } }
    }
    $zeilen = [regex]::Matches($html, '(?s)<tr>\s*<td>(?<v>\d+\.\d+)</td>\s*<td>\d{2}\.\d{2}\.\d{4}</td>.*?</tr>')
    if ($zeilen.Count -gt 0) {
        $letzte = $zeilen[$zeilen.Count - 1]
        $stellen += @{ Ort = "Versionshistorie, Zeile $($letzte.Groups['v'].Value)"; Start = $letzte.Index; Text = $letzte.Value; Muster = '(?i)(?<=<td>\s*)Arbeitsfassung\b|\bArbeitsfassung,\s+nicht\s+veröffentlicht' }
    }
    foreach ($stelle in $stellen) {
        foreach ($wort in [regex]::Matches($stelle.Text, $stelle.Muster)) {
            $zeile = ([regex]::Matches($html.Substring(0, $stelle.Start + $wort.Index), '\n')).Count + 1
            [pscustomobject]@{ Zeile = $zeile; Ort = $stelle.Ort }
        }
    }
}

# Bricht bei einer Arbeitsfassung ab; mit -Erlaubt nur Warnung. Gibt zurück, ob
# das Buch eine Arbeitsfassung ist.
function Test-Arbeitsfassung {
    param([Parameter(Mandatory)][string]$Pfad, [switch]$Erlaubt)
    $fundstellen = @(Get-ArbeitsfassungFundstellen -Pfad $Pfad)
    if ($fundstellen.Count -eq 0) { return $false }
    $liste = ($fundstellen | ForEach-Object { "${Pfad}:$($_.Zeile) ($($_.Ort))" }) -join '; '
    if (-not $Erlaubt) {
        throw "Paket abgebrochen, das Buch ist noch eine Arbeitsfassung: $liste. Vermerk mit der endgültigen Fassung entfernen; nur für Probeläufe -ArbeitsfassungErlaubt."
    }
    Write-Warning "PROBEPAKET, NICHT HOCHLADEN: Das Buch ist noch eine Arbeitsfassung: $liste."
    return $true
}

# Einzige Liste der öffentlichen Dateien für FTP-Paket (build-upload.ps1) und
# lokale Vorschau (vorschau.ps1). Die von scripts/web/build_static_pages.py
# erzeugten Seiten kommen dazu, sobald buch.html vorhanden ist
# (docs/AUFFINDBARKEIT.md); kennungen.txt und teaser.json sind Arbeitsdateien.
function Get-PaketDateien {
    param([Parameter(Mandatory)][string]$Projekt)
    $dateien = @(
        ".htaccess", "admin.html", "datenschutz.html", "handout-pdf.html",
        "handout.html", "impressum.html", "index.html", "lesen.html", "pdf.html",
        # Anhang-Seite (R07, R46): Viewer, der den Anhang aus der Buchfassung herausschneidet.
        "anhang.html",
        # Blick in die Werkstatt: wie eine Geschichte entsteht (Menüpunkt und Teaser auf index.html).
        "werkstatt.html",
        "assets/css/legal.css", "assets/css/styles.css",
        # Webschriften der Geschichte (R27); lesen.html und story/current laden sie von hier.
        "assets/fonts/Fraunces-Variable.woff2", "assets/fonts/WorkSans-Regular.woff2",
        "assets/fonts/WorkSans-Italic.woff2", "assets/fonts/WorkSans-Bold.woff2",
        "assets/fonts/IBMPlexMono-Regular.woff2", "assets/fonts/IBMPlexMono-Italic.woff2",
        "assets/fonts/IBMPlexMono-Medium.woff2",
        "assets/fonts/Fraunces-OFL.txt", "assets/fonts/WorkSans-OFL.txt",
        "assets/fonts/IBMPlexMono-OFL.txt", "assets/fonts/HERKUNFT.txt",
        "assets/audio/v1-43-01-ki-praxis-statt-hype.mp3",
        "assets/audio/v1-43-02-vergessener-klick.mp3",
        "assets/audio/v1-43-03-gruene-haken.mp3",
        "assets/img/favicon.png", "assets/img/reling-it-logo.svg",
        "assets/img/reling-it-podcast-cover.png",
        # Trailer im Hero der Startseite mit Standbild (docs/TRAILER.md).
        "assets/img/trailer-poster.jpg", "assets/video/fahrt-zum-kunden-trailer.mp4",
        # Dezember-Trailer mit Player und Standbild (docs/TRAILER.md).
        "assets/img/trailer-dezember-2026-poster.jpg", "assets/video/reling-it-dezember-2026-trailer.mp4",
        # Bildmarken von Navis und Lumen auf der Startseite (R11); Ancora bleibt draußen.
        "assets/img/avatare/navis.svg", "assets/img/avatare/lumen.svg",
        "assets/js/admin.js", "assets/js/app.js", "assets/js/handout-viewer.js",
        "assets/js/pdf-viewer.js", "assets/js/story-viewer.js",
        "assets/js/supabase-config.js",
        "story/current/fahrt-zum-kunden.html", "story/current/geschichte.pdf",
        "story/current/workshop-handout.html", "story/current/workshop-handout.pdf"
    )
    if (Test-Path -LiteralPath (Join-Path $Projekt "buch.html") -PathType Leaf) {
        $dateien += @("buch.html", "ueber.html", "sitemap.xml", "llms.txt", "assets/css/buch.css")
        foreach ($ordner in @("geschichten", "assets/img/buch")) {
            $pfad = Join-Path $Projekt $ordner
            if (-not (Test-Path -LiteralPath $pfad -PathType Container)) { continue }
            $dateien += @(Get-ChildItem -LiteralPath $pfad -File |
                Where-Object { $_.Name -notin @("kennungen.txt", "teaser.json") } |
                Sort-Object Name |
                ForEach-Object { "$ordner/$($_.Name)" })
        }
    }
    return $dateien
}
