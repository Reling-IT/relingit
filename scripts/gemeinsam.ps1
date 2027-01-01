# Gemeinsame Funktionen für ci-check.ps1, publish-release.ps1, build-upload.ps1,
# vorschau.ps1, live-pruefen.ps1 und pruefe-upload-https.ps1. Wird per
# Dot-Sourcing geladen und führt selbst nichts aus.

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

# Entfernt Auszeichnung, löst Entities auf und fasst Leerraum zusammen, damit
# der Vermerk unabhängig von der Schreibweise im HTML gefunden wird.
function ConvertTo-Lesetext([string]$Html) {
    $text = [regex]::Replace($Html, '(?i)</?(?:div|p|br|li|h[1-6]|section|span)\b[^>]*>', ' ') -replace '<[^>]+>', ''
    $text = [System.Net.WebUtility]::HtmlDecode($text) -replace '[\u00AD\u200B]', ''
    return ($text -replace '\s+', ' ').Trim()
}

# Sucht den Vermerk „Arbeitsfassung“ dort, wo er den Stand des Buchs angibt: auf
# dem Deckblatt (section.cover, sonst div.cover-meta; p.cover-whatsnew) und in der letzten Zeile der
# Versionshistorie. Buchtext, ältere Zeilen und HTML-Kommentare zählen nicht. In
# der Historie zählt jede Nennung, außer in Anführungszeichen wie in der Zeile
# zu v1.43 („Vermerk ‚Arbeitsfassung‘ … entfernt“). Im Zweifel bricht
# die Regel lieber laut ab. Gibt je Stelle Zeile und Ort zurück. Einzige Regel
# für build-upload.ps1 und publish-release.ps1; ci-check.ps1 prüft sie bewusst
# nicht, damit Arbeitsstände prüfbar bleiben.
function Get-ArbeitsfassungFundstellen {
    param([Parameter(Mandatory)][string]$Pfad)
    $html = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $Pfad).ProviderPath)
    # Kommentare gleich lang leeren, damit die Zeilennummern stimmen.
    $html = [regex]::Replace($html, '(?s)<!--.*?-->', { param($m) $m.Value -replace '[^\r\n]', ' ' })
    $stellen = @()
    foreach ($bereich in @(
        @{ Ort = "Deckblatt"; Muster = '(?s)<section\b[^>]*\bclass="cover"[^>]*>.*?</section>|<div\b[^>]*\bclass="cover-meta"[^>]*>.*?</div>' },
        @{ Ort = "Deckblatt, Kasten Neu in"; Muster = '(?s)<p\b[^>]*\bclass="cover-whatsnew"[^>]*>.*?</p>' }
    )) {
        foreach ($treffer in [regex]::Matches($html, $bereich.Muster)) {
            $stellen += @{ Ort = $bereich.Ort; Start = $treffer.Index; Text = $treffer.Value; Muster = '(?i)\bArbeitsfassung\b' }
        }
    }
    $zeilen = [regex]::Matches($html, '(?s)<tr\b[^>]*>\s*<td\b[^>]*>\s*(?<v>\d+\.\d+)\s*</td>\s*<td\b[^>]*>\s*\d{2}\.\d{2}\.\d{4}\s*</td>\s*<td\b[^>]*>(?<t>.*?)</td>')
    if ($zeilen.Count -gt 0) {
        $letzte = $zeilen[$zeilen.Count - 1]
        # U+201E, U+201A und " vor dem Wort: Erwähnung in Anführungszeichen.
        $stellen += @{ Ort = "Versionshistorie, Zeile $($letzte.Groups['v'].Value)"; Start = $letzte.Groups['t'].Index; Text = $letzte.Groups['t'].Value
            Muster = '(?i)(?<![\u201E\u201A"])\bArbeitsfassung\b' }
    }
    foreach ($stelle in $stellen) {
        if ((ConvertTo-Lesetext $stelle.Text) -notmatch $stelle.Muster) { continue }
        # Zeile des Worts, falls es unzerlegt im HTML steht, sonst Anfang des Bereichs.
        $wort = [regex]::Match($stelle.Text, '(?i)\bArbeitsfassung\b')
        $zeile = ([regex]::Matches($html.Substring(0, $stelle.Start + $(if ($wort.Success) { $wort.Index } else { 0 })), '\n')).Count + 1
        [pscustomobject]@{ Zeile = $zeile; Ort = $stelle.Ort }
    }
}

# Abbruch oder, mit -Erlaubt, Warnung. Gemeinsam für HTML und PDF.
function Write-ArbeitsfassungMeldung([string]$Liste, [switch]$Erlaubt) {
    if (-not $Erlaubt) {
        throw "Paket abgebrochen, das Buch ist noch eine Arbeitsfassung: $Liste. Vermerk mit der endgültigen Fassung entfernen und die PDF neu erzeugen; nur für Probeläufe -ArbeitsfassungErlaubt."
    }
    Write-Warning "PROBEPAKET, NICHT HOCHLADEN: Das Buch ist noch eine Arbeitsfassung: $Liste."
}

# Prüft die HTML-Fassung. Gibt zurück, ob sie eine Arbeitsfassung ist.
function Test-Arbeitsfassung {
    param([Parameter(Mandatory)][string]$Pfad, [switch]$Erlaubt)
    $fundstellen = @(Get-ArbeitsfassungFundstellen -Pfad $Pfad)
    if ($fundstellen.Count -eq 0) { return $false }
    Write-ArbeitsfassungMeldung -Liste (($fundstellen | ForEach-Object { "${Pfad}:$($_.Zeile) ($($_.Ort))" }) -join '; ') -Erlaubt:$Erlaubt
    return $true
}

# Prüft das Deckblatt der PDF: Die Versionsnummer bleibt beim Fertigstellen
# gleich, eine nicht neu erzeugte PDF fiele sonst nicht auf. Ohne lesbare Seite
# (pdftotext fehlt) gibt es eine Warnung und $null statt $false; build-upload.ps1
# vermerkt das im Manifest, freigabe-pruefen.ps1 lässt G6 dann offen.
function Test-ArbeitsfassungPdf {
    param([Parameter(Mandatory)][string]$Pfad, [string]$Anzeige = $Pfad, [switch]$Erlaubt)
    $pdfToText = Get-Command pdftotext -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $text = ""
    $exit = -1
    if ($pdfToText) {
        $vorher = [Console]::OutputEncoding
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        try {
            $text = (& $pdfToText.Source -f 1 -l 1 -enc UTF-8 $Pfad - 2>$null) -join "`n"
            $exit = $LASTEXITCODE
        } finally { [Console]::OutputEncoding = $vorher }
    }
    if ($exit -ne 0) {
        Write-Warning "Deckblatt von $Anzeige nicht lesbar (pdftotext fehlt oder meldet einen Fehler). Bitte von Hand prüfen, dass dort nicht 'Arbeitsfassung' steht."
        return $null
    }
    if (($text -replace '\u00AD', '') -notmatch '(?i)\bArbeitsfassung\b') { return $false }
    Write-ArbeitsfassungMeldung -Liste "$Anzeige, Seite 1 (Deckblatt der PDF)" -Erlaubt:$Erlaubt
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
        # Systemlandschaft für Leser (Link auf anhang.html); ihre Bilder kommen unten als Ordner dazu.
        "systemlandschaft.html", "assets/css/systemlandschaft.css", "assets/js/systemlandschaft.js",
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
        foreach ($ordner in @("geschichten", "assets/img/buch", "assets/img/landschaft")) {
            $pfad = Join-Path $Projekt $ordner
            if (-not (Test-Path -LiteralPath $pfad -PathType Container)) { continue }
            $dateien += @(Get-ChildItem -LiteralPath $pfad -File |
                Where-Object { $_.Name -notin @("kennungen.txt", "teaser.json") } |
                Sort-Object Name |
                ForEach-Object { "$ordner/$($_.Name)" })
        }
    }
    # Ringbuch zum Umblättern für das Handy (docs/RINGBUCH.md): der ganze Ordner.
    if (Test-Path -LiteralPath (Join-Path $Projekt "ringbuch/index.html") -PathType Leaf) {
        $dateien += @(Get-ChildItem -LiteralPath (Join-Path $Projekt "ringbuch") -File |
            Sort-Object Name | ForEach-Object { "ringbuch/$($_.Name)" })
    }
    return $dateien
}

# --- Vergleich mit dem Live-Stand (live-pruefen.ps1, pruefe-upload-https.ps1) ---

# Bytes mit LF statt CRLF. ISO-8859-1 bildet jedes Byte 1:1 auf ein Zeichen ab,
# daher bleibt der übrige Inhalt (auch UTF-8) unverändert.
function ConvertTo-LfBytes([byte[]]$Bytes) {
    $latin1 = [System.Text.Encoding]::GetEncoding(28591)
    return $latin1.GetBytes($latin1.GetString($Bytes).Replace("`r`n", "`n"))
}

# Ersetzt die Rückfallwerte, die publish-release.ps1 bei jedem Release setzt,
# durch X (gleiche Regeln wie ConvertTo-ReleaseNeutralLine dort). Ändert sich
# nur die Buchfassung, ist ein FTP-Upload nicht nötig (q15); die Webspace-Dateien
# dürfen dann in genau diesen Werten vom lokalen Stand abweichen.
function ConvertTo-ReleaseNeutralBytes([byte[]]$Bytes) {
    $latin1 = [System.Text.Encoding]::GetEncoding(28591)
    $text = $latin1.GetString($Bytes)
    $text = $text -replace '(version:\s*")[^"]*(")', '${1}X${2}'
    $text = $text -replace '(date:\s*")[^"]*(")', '${1}X${2}'
    $text = $text -replace '(pageCount:\s*)\d+', '${1}X'
    $text = $text -replace '(data-page-count>)\d+(<)', '${1}X${2}'
    $text = $text -replace '(id="story-release">)Version\s+[^<]+(<)', '${1}X${2}'
    return $latin1.GetBytes($text)
}

# SHA-256 (klein geschrieben) und Größe von Bytes: mit -Text nach Normalisierung
# der Zeilenenden, mit -OhneRueckfallwerte zusätzlich ohne die Release-Rückfallwerte.
function Get-BytesHash {
    param([byte[]]$Bytes, [switch]$Text, [switch]$OhneRueckfallwerte)
    if ($null -eq $Bytes) { $Bytes = [byte[]]::new(0) }
    # Leere Datei (z. B. nach abgebrochenem Upload): nichts zu normalisieren. PowerShell gäbe
    # ein leeres Array als $null zurück, und der ganze Abgleich bräche ab.
    if ($Bytes.Length -gt 0) {
        if ($Text -or $OhneRueckfallwerte) { $Bytes = ConvertTo-LfBytes $Bytes }
        if ($OhneRueckfallwerte) { $Bytes = ConvertTo-ReleaseNeutralBytes $Bytes }
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $hash = ([System.BitConverter]::ToString($sha.ComputeHash($Bytes)) -replace '-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
    return [pscustomobject]@{ Hash = $hash; Groesse = $Bytes.Length }
}

# Erkennt die Prüfseite des Hosters am Seitentitel; sie kommt mit Status 200 statt des
# Inhalts. StreamReader bestimmt die Zeichenkodierung wie [System.IO.File]::ReadAllText.
function Test-HosterPruefseiteBytes([byte[]]$Bytes) {
    if ($null -eq $Bytes -or $Bytes.Length -eq 0) { return $false }
    $leser = [System.IO.StreamReader]::new([System.IO.MemoryStream]::new($Bytes))
    try { return $leser.ReadToEnd() -match '<title>\s*One moment, please' } finally { $leser.Dispose() }
}
