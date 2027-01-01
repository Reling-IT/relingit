param(
    [ValidateRange(0, 9999)]
    [int]$PageCount = 0,
    [string]$Suffix = "",
    # Git-Stand, gegen den Handout- und FTP-Änderungen verglichen werden.
    # Standard: letzter Commit, der die veröffentlichte Geschichte geändert hat.
    [string]$VergleichMit = "",
    # Nur für den Notfall ohne Poppler: überspringt den Vergleich der
    # PDF-Version mit dem Deckblatt der HTML-Quelle. Die PDF dann von Hand prüfen.
    [switch]$OhnePdfVersionspruefung,
    # Wird an build-upload.ps1 weitergegeben: Paket ohne Podcast-MP3, z. B. für
    # Textkorrekturen. Die Live-MP3 bleiben beim Upload unverändert.
    [switch]$OhneAudio,
    # Nur für Probeläufe, wird an build-upload.ps1 weitergegeben: Paket trotz
    # des Vermerks „Arbeitsfassung“ im Buch.
    [switch]$ArbeitsfassungErlaubt,
    # Nur lesende Live-Prüfung nach dem Upload (R87): story_release, Speicher
    # story/current und Webspace gegen den lokalen Stand. Ändert nichts und
    # startet keine Veröffentlichung. Siehe scripts/live-pruefen.ps1.
    [switch]$NurPruefen,
    # Erzeugt die PDF vor allen weiteren Prüfungen neu aus der HTML-Quelle (R103).
    # Voreinstellung aus: Dann wird die vorhandene PDF aus source verwendet.
    [switch]$PdfErzeugen,
    # Python der Renderumgebung für -PdfErzeugen (docs/PDF-ERZEUGEN.md). Ohne
    # Angabe gilt RELINGIT_PDF_PYTHON, sonst das gefundene Python 3.
    [string]$PdfPython = $env:RELINGIT_PDF_PYTHON
)

if ($NurPruefen) {
    & "$PSScriptRoot/live-pruefen.ps1"
    exit $LASTEXITCODE
}

# Einziger vorgesehener Ablauf für eine neue Story-Version:
# source prüfen -> lokale Veröffentlichung aktualisieren -> FTP-Paket bauen
# -> Werte und Dateien für den Admin-Bereich ausgeben (Standardweg, q15).
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot

. (Join-Path $PSScriptRoot "gemeinsam.ps1")
Set-Location -LiteralPath $projectRoot

$sourceHtml = "source/fahrt-zum-kunden.html"
$sourcePdf = "source/Die-Fahrt-zum-Kunden.pdf"
$storyHtml = "story/current/fahrt-zum-kunden.html"
$storyPdf = "story/current/geschichte.pdf"

if ($PSBoundParameters.ContainsKey('PdfPython') -and -not $PdfErzeugen) {
    throw "-PdfPython wirkt nur zusammen mit -PdfErzeugen."
}

foreach ($file in @($sourceHtml, $sourcePdf)) {
    if ($PdfErzeugen -and $file -eq $sourcePdf) { continue }
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "Neue Quelldatei fehlt: $file"
    }
}

$html = Get-Content -Raw -LiteralPath $sourceHtml
$meta = [regex]::Match($html, '<div\s+class="cover-meta">(?<content>[\s\S]*?)</div>')
$versionMatch = [regex]::Match($meta.Groups['content'].Value, '<span>\s*Version\s+(?<version>\d+\.\d+)\s*</span>')
$dateMatch = [regex]::Match($meta.Groups['content'].Value, '<span>\s*(?<date>\d{2}\.\d{2}\.\d{4})\s*</span>')
$historyRows = [regex]::Matches(
    $html,
    '<tr>\s*<td>(?<version>\d+\.\d+)</td>\s*<td>(?<date>\d{2}\.\d{2}\.\d{4})</td>',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
if (-not $meta.Success -or -not $versionMatch.Success -or -not $dateMatch.Success -or $historyRows.Count -eq 0) {
    throw "Version oder Datum der neuen HTML-Datei ist nicht eindeutig lesbar."
}

$version = $versionMatch.Groups['version'].Value
$numericVersion = [version]$version
$latestHistory = $historyRows[$historyRows.Count - 1]
$historyVersions = @($historyRows | ForEach-Object { [version]$_.Groups['version'].Value })
$highestVersion = $historyVersions | Sort-Object -Descending | Select-Object -First 1
if ($numericVersion -ne $highestVersion) {
    throw "Deckblatt-Version $version ist nicht die höchste Version der Historie ($highestVersion)."
}
if ($latestHistory.Groups['version'].Value -ne $version) {
    throw "Der letzte Historieneintrag gehört nicht zu Version $version."
}
if ($latestHistory.Groups['date'].Value -ne $dateMatch.Groups['date'].Value) {
    throw "Deckblatt-Datum und Datum des letzten Historieneintrags widersprechen sich."
}
# Vor allen Änderungen prüfen: build-upload.ps1 bricht sonst erst ab, wenn
# story/current schon ersetzt ist. Die Regel steht in scripts/gemeinsam.ps1.
$istArbeitsfassung = Test-Arbeitsfassung -Pfad $sourceHtml -Erlaubt:$ArbeitsfassungErlaubt
if ($html -match 'fonts\.(?:googleapis|gstatic)\.com') {
    throw "Die neue HTML-Datei enthält einen externen Google-Fonts-Aufruf."
}

# Rendert die Quelle in einen temporären Ordner und prüft dort das Layout.
# Ändert nichts in source oder story/current und installiert nichts. Bei einem
# Abbruch bleibt der temporäre Ordner zur Ansicht liegen.
function New-GepruefteStoryPdf([string]$Quelle, [string]$PythonPfad) {
    $unveraendert = "Es wurde nichts installiert; source und story/current bleiben unverändert (Einrichtung: docs/PDF-ERZEUGEN.md)."
    if ($PythonPfad) {
        $python = $null
        $befehl = Get-Command $PythonPfad -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($befehl) {
            $ausgabe = & $befehl.Source --version 2>&1
            if ($LASTEXITCODE -eq 0 -and "$ausgabe" -match 'Python 3\.') { $python = @{ Befehl = $befehl.Source; Vorab = @() } }
        }
        if (-not $python) { throw "PDF-Erzeugung: Unter '$PythonPfad' (-PdfPython oder RELINGIT_PDF_PYTHON) gibt es kein lauffähiges Python 3. $unveraendert" }
    } else {
        $python = Get-Python3Aufruf
        if (-not $python) { throw "PDF-Erzeugung: Python 3 fehlt. Renderumgebung mit -PdfPython oder RELINGIT_PDF_PYTHON angeben. $unveraendert" }
    }

    $ordner = Join-Path ([System.IO.Path]::GetTempPath()) "relingit-pdf-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Path $ordner | Out-Null
    $pdf = Join-Path $ordner "Die-Fahrt-zum-Kunden.pdf"
    Write-Host "PDF-Erzeugung in temporärem Ordner: $ordner"

    # Beide Python-Skripte schreiben UTF-8.
    $previousOutputEncoding = [Console]::OutputEncoding
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    try {
        $renderText = @(& $python.Befehl @($python.Vorab) "scripts/pdf/render_story_pdf.py" --source $Quelle --out $pdf)
        $renderExit = $LASTEXITCODE
        $renderText | ForEach-Object { Write-Host $_ }
        if ($renderExit -ne 0) { throw "PDF-Erzeugung fehlgeschlagen (render_story_pdf.py Exit $renderExit). Ursache steht in der Ausgabe darüber, zum Beispiel ein fehlendes Python-Paket oder ein fehlender Browser. $unveraendert" }
        $seiten = [regex]::Match(($renderText -join "`n"), '(?m)^OK -> .*\| Seiten: (?<n>\d+) \|')
        if (-not $seiten.Success -or -not (Test-Path -LiteralPath $pdf -PathType Leaf)) {
            throw "PDF-Erzeugung: render_story_pdf.py meldet keine Seitenzahl oder hat keine PDF geschrieben. $unveraendert"
        }

        & $python.Befehl @($python.Vorab) "scripts/pdf/verify_layout.py" --source $Quelle --pdf $pdf --no-render | ForEach-Object { Write-Host $_ }
        $layoutExit = $LASTEXITCODE
        if ($layoutExit -ne 0) { throw "Layoutprüfung der neuen PDF nicht bestanden (verify_layout.py Exit $layoutExit; 1 = Layoutfehler, 2 = Werkzeug fehlt). PDF zur Ansicht: $pdf. $unveraendert" }
    } finally { [Console]::OutputEncoding = $previousOutputEncoding }
    return [pscustomobject]@{ Ordner = $ordner; Pdf = $pdf; Seiten = [int]$seiten.Groups['n'].Value }
}

# Alle folgenden Prüfungen lesen $neuePdf: ohne -PdfErzeugen die PDF in source,
# sonst die eben erzeugte im temporären Ordner.
$neuePdf = $sourcePdf
if ($PdfErzeugen) {
    $erzeugt = New-GepruefteStoryPdf -Quelle $sourceHtml -PythonPfad $PdfPython
    $neuePdf = $erzeugt.Pdf
}

$pdfStream = [System.IO.File]::OpenRead((Resolve-Path $neuePdf))
try {
    $header = New-Object byte[] 5
    [void]$pdfStream.Read($header, 0, 5)
    if ([System.Text.Encoding]::ASCII.GetString($header) -ne "%PDF-") {
        throw "Die neue PDF-Datei besitzt keine gültige PDF-Kennung."
    }
} finally { $pdfStream.Dispose() }

# Wenn pdfinfo vorhanden ist, wird die Seitenzahl direkt aus der neuen PDF
# gelesen. Damit kann keine alte oder versehentlich geschätzte Zahl in die LP.
$pdfInfoCommand = Get-Command pdfinfo -ErrorAction SilentlyContinue
if ($pdfInfoCommand) {
    $pdfInfo = & $pdfInfoCommand.Source $neuePdf
    $pageMatch = [regex]::Match(($pdfInfo -join "`n"), '(?m)^Pages:\s+(?<count>\d+)\s*$')
    if (-not $pageMatch.Success) { throw "PDF-Seitenzahl konnte nicht gelesen werden." }
    $detectedPageCount = [int]$pageMatch.Groups['count'].Value
    if ($PageCount -gt 0 -and $PageCount -ne $detectedPageCount) {
        throw "Angegebene Seitenzahl $PageCount widerspricht der PDF ($detectedPageCount)."
    }
    $PageCount = $detectedPageCount
} elseif ($PageCount -eq 0) {
    throw "pdfinfo fehlt. Bitte Seitenzahl ersatzweise mit -PageCount angeben."
}
if ($PdfErzeugen -and $PageCount -ne $erzeugt.Seiten) {
    throw "Seitenzahl widersprüchlich: render_story_pdf.py meldet $($erzeugt.Seiten), geprüft wurden $PageCount. source und story/current bleiben unverändert."
}
# Andere Seitenzahl bei gleicher Fassung ist nur ein Hinweis, kein Abbruch
# (Entscheidung Product Owner 26.12.2026). Vergleichswert ist der letzte Release-Stand in app.js.
if ($PdfErzeugen) {
    $bisher = [regex]::Match((Get-Content -Raw -LiteralPath "assets/js/app.js"), 'fallbackRelease\s*=\s*\{[^}]*?version:\s*"(?<v>[^"]+)"[^}]*?pageCount:\s*(?<n>\d+)')
    if ($bisher.Success -and $bisher.Groups['v'].Value -eq $version -and [int]$bisher.Groups['n'].Value -ne $PageCount) {
        Write-Host "HINWEIS: Seitenzahl der Fassung $version geändert: bisher $($bisher.Groups['n'].Value), neu $PageCount. Umbruch ansehen; der Lauf geht weiter."
    }
}

# Die PDF muss zur HTML-Quelle passen: Die Version auf dem Deckblatt (erste
# Seite) wird per pdftotext gelesen und mit dem Deckblatt der HTML verglichen.
# So kann keine alte PDF neben einer neuen HTML veröffentlicht werden.
# Ohne pdftotext wird abgebrochen; nur der ausdrückliche Schalter
# -OhnePdfVersionspruefung lässt den Lauf mit sichtbarer Warnung weiter.
$pdfToTextCommand = Get-Command pdftotext -ErrorAction SilentlyContinue
if ($pdfToTextCommand) {
    $previousOutputEncoding = [Console]::OutputEncoding
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    try {
        $coverText = (& $pdfToTextCommand.Source -f 1 -l 1 -enc UTF-8 $neuePdf -) -join "`n"
        $pdfToTextExit = $LASTEXITCODE
    } finally { [Console]::OutputEncoding = $previousOutputEncoding }
    if ($pdfToTextExit -ne 0) {
        throw "pdftotext konnte die erste Seite von $neuePdf nicht lesen (Exit-Code $pdfToTextExit)."
    }
    $pdfVersions = @([regex]::Matches($coverText, '\bVersion\s+(?<v>\d+\.\d+)\b') |
        ForEach-Object { $_.Groups['v'].Value } | Select-Object -Unique)
    if ($pdfVersions.Count -eq 0) {
        throw "Auf dem Deckblatt (Seite 1) von $neuePdf steht keine lesbare Versionsangabe 'Version X.YY'."
    }
    if ($pdfVersions.Count -gt 1) {
        throw "Deckblatt von $neuePdf nennt mehrere Versionen ($($pdfVersions -join ', ')); erwartet: $version."
    }
    if ($pdfVersions[0] -ne $version) {
        throw "PDF passt nicht zur HTML-Quelle: $neuePdf trägt Version $($pdfVersions[0]), $sourceHtml Version $version. Bitte die PDF aus der aktuellen HTML neu erzeugen (docs/PDF-ERZEUGEN.md)."
    }
    Write-Host "OK: PDF-Deckblatt trägt Version $version wie die HTML-Quelle."
} elseif ($OhnePdfVersionspruefung) {
    Write-Warning "pdftotext fehlt; die PDF-Version wird auf ausdrücklichen Wunsch (-OhnePdfVersionspruefung) NICHT geprüft. Deckblatt von $sourcePdf bitte von Hand auf Version $version prüfen."
} else {
    throw "pdftotext fehlt (Poppler). Die PDF-Version kann nicht gegen das Deckblatt ($version) geprüft werden. Poppler installieren oder bewusst mit -OhnePdfVersionspruefung starten und die PDF von Hand prüfen."
}

# Auch die PDF darf den Vermerk nicht mehr tragen; die Versionsnummer allein zeigt das nicht.
if (Test-ArbeitsfassungPdf -Pfad $neuePdf -Anzeige $sourcePdf -Erlaubt:$ArbeitsfassungErlaubt) { $istArbeitsfassung = $true }

$culture = [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
$releaseDate = [datetime]::ParseExact($dateMatch.Groups['date'].Value, 'dd.MM.yyyy', $culture)
$displayDate = $releaseDate.ToString('d. MMMM yyyy', $culture)

# Statische Seiten (docs/AUFFINDBARKEIT.md): Python und Kennungen VOR dem
# Überschreiben von story/current prüfen, damit ein Abbruch nichts halb ersetzt.
$staticPagesScript = "scripts/web/build_static_pages.py"
$python = $null
if (Test-Path -LiteralPath $staticPagesScript -PathType Leaf) {
    $python = Get-Python3Aufruf
    if (-not $python) { throw "Python 3 fehlt: $staticPagesScript kann die statischen Seiten nicht erzeugen. story/current bleibt unverändert." }
    & $python.Befehl @($python.Vorab) -I $staticPagesScript --root $projectRoot --quelle $sourceHtml --nur-kennungen
    if ($LASTEXITCODE -ne 0) { throw "Neue Buchfassung passt nicht zu den veröffentlichten Kennungen (Exit $LASTEXITCODE). story/current bleibt unverändert." }
}
# Ringbuch für das Handy (docs/RINGBUCH.md): Jede Geschichte braucht ihre feste Nummer, auch das vor dem Überschreiben prüfen.
$ringbuchScript = "scripts/web/build_ringbuch.py"
$ringbuchPython = $null
if (Test-Path -LiteralPath $ringbuchScript -PathType Leaf) {
    $ringbuchPython = Get-Python3Aufruf
    if (-not $ringbuchPython) { throw "Python 3 fehlt: $ringbuchScript kann das Ringbuch nicht erzeugen. story/current bleibt unverändert." }
    & $ringbuchPython.Befehl @($ringbuchPython.Vorab) -I $ringbuchScript --root $projectRoot --quelle $sourceHtml --nur-quelle
    if ($LASTEXITCODE -ne 0) { throw "Neue Buchfassung passt nicht zum Ringbuch (Exit $LASTEXITCODE, docs/RINGBUCH.md). story/current bleibt unverändert." }
}

# Erst nach allen Eingangsprüfungen werden die öffentlichen Dateien ersetzt.
if ($PdfErzeugen) {
    Copy-Item -LiteralPath $neuePdf -Destination $sourcePdf -Force
    Write-Host "OK: $sourcePdf aus $sourceHtml neu erzeugt, $PageCount Seiten, Layoutprüfung bestanden."
}
Copy-Item -LiteralPath $sourceHtml -Destination $storyHtml -Force
Copy-Item -LiteralPath $sourcePdf -Destination $storyPdf -Force
if ($PdfErzeugen) {
    # Erst nach dem Ersetzen aufräumen: Ein gesperrter Ordner darf keinen halben Stand hinterlassen.
    try { Remove-Item -LiteralPath $erzeugt.Ordner -Recurse -Force -ErrorAction Stop }
    catch { Write-Warning "Temporärer Ordner blieb liegen, bitte von Hand löschen: $($erzeugt.Ordner) ($($_.Exception.Message))" }
}

# Statische Seiten für Suchmaschinen und Verweise (buch.html, geschichten/,
# sitemap.xml) aus der neuen Buchfassung erzeugen. Bricht ab, wenn eine
# veröffentlichte Kennung entfallen würde (docs/AUFFINDBARKEIT.md).
if ($python) {
    & $python.Befehl @($python.Vorab) -I $staticPagesScript --root $projectRoot
    if ($LASTEXITCODE -ne 0) { throw "Statische Seiten konnten nicht erzeugt werden (Exit $LASTEXITCODE)." }
}
if ($ringbuchPython) {
    & $ringbuchPython.Befehl @($ringbuchPython.Vorab) -I $ringbuchScript --root $projectRoot
    if ($LASTEXITCODE -ne 0) { throw "Ringbuch konnte nicht erzeugt werden (Exit $LASTEXITCODE)." }
}

$appPath = "assets/js/app.js"
$app = Get-Content -Raw -LiteralPath $appPath
$app = [regex]::Replace($app, '(fallbackRelease\s*=\s*\{[\s\S]*?version:\s*")[^"]+("[\s\S]*?date:\s*")[^"]+("[\s\S]*?pageCount:\s*)\d+', "`${1}$version`${2}$displayDate`${3}$PageCount", 1)
Set-Content -LiteralPath $appPath -Value $app -Encoding utf8 -NoNewline

# Leseansicht und Anhang-Seite (R07) tragen denselben Rückfallstand.
foreach ($readerPath in @("lesen.html", "anhang.html")) {
    $reader = Get-Content -Raw -LiteralPath $readerPath
    $reader = [regex]::Replace($reader, '(<strong\s+id="story-release">)Version\s+[^<]+(</strong>)', "`${1}Version $version · $displayDate`${2}", 1)
    Set-Content -LiteralPath $readerPath -Value $reader -Encoding utf8 -NoNewline
}

# Die statische Seitenzahl der LP gilt ohne JavaScript und bis Supabase antwortet.
# Sie muss deshalb denselben Wert wie fallbackRelease erhalten.
$landingPath = "index.html"
$landing = Get-Content -Raw -LiteralPath $landingPath
$pageCountPattern = '(<span\s+data-page-count>)\d+(</span>)'
if ([regex]::Matches($landing, $pageCountPattern).Count -ne 1) {
    throw "Seitenzahl in $landingPath ist nicht eindeutig lesbar (<span data-page-count>)."
}
$landing = [regex]::Replace($landing, $pageCountPattern, "`${1}$PageCount`${2}", 1)
Set-Content -LiteralPath $landingPath -Value $landing -Encoding utf8 -NoNewline

& "$PSScriptRoot/ci-check.ps1"

# Aufbewahrungsregel für archive/ftp-packages (R49, docs/ABLAUF.md):
# Die drei neuesten Pakete bleiben, ältere werden nur GEMELDET. Pakete mit der
# Markierungsdatei GESCHUETZT.txt werden nie gemeldet. Die Funktion löscht,
# verschiebt und ändert nichts. Sie liest nur Verzeichnisnamen und prüft nur,
# ob die Markierungsdatei existiert (Dateisystem-Metadaten, kein Dateiinhalt),
# damit OneDrive-Platzhalter nicht heruntergeladen werden.
# Sortiert wird nach dem Zeitstempel im Ordnernamen (yyyyMMdd-HHmmss-fff),
# nicht nach dem Änderungsdatum. Andere Namen zählen nicht als Paket.
function Get-FtpPaketAufbewahrung {
    param(
        [Parameter(Mandatory)][string]$ArchivOrdner,
        [ValidateRange(0, 999)][int]$Behalten = 3,
        [string]$Markierung = "GESCHUETZT.txt"
    )
    $ergebnis = [pscustomobject]@{
        ArchivOrdner = $ArchivOrdner
        Regel        = $Behalten
        OrdnerFehlt  = $false
        Pakete       = @()
        Behalten     = @()
        Geschuetzt   = @()
        Melden       = @()
        Unbekannt    = @()
    }
    if (-not [System.IO.Directory]::Exists($ArchivOrdner)) {
        $ergebnis.OrdnerFehlt = $true
        return $ergebnis
    }
    $invariant = [System.Globalization.CultureInfo]::InvariantCulture
    $pakete = @()
    $unbekannt = @()
    # Nur die direkte Ebene, nur Verzeichnisnamen; keine Rekursion, keine Größen.
    foreach ($ordner in [System.IO.Directory]::EnumerateDirectories($ArchivOrdner)) {
        $name = [System.IO.Path]::GetFileName($ordner)
        $zeit = [datetime]::MinValue
        if ($name -match '^\d{8}-\d{6}-\d{3}$' -and
            [datetime]::TryParseExact($name, 'yyyyMMdd-HHmmss-fff', $invariant,
                [System.Globalization.DateTimeStyles]::None, [ref]$zeit)) {
            $pakete += [pscustomobject]@{
                Name        = $name
                Zeitstempel = $zeit
                Geschuetzt  = [System.IO.File]::Exists((Join-Path $ordner $Markierung))
            }
        } else {
            $unbekannt += $name
        }
    }
    $sortiert = @($pakete | Sort-Object -Property Zeitstempel -Descending)
    $aelter = @($sortiert | Select-Object -Skip $Behalten)
    $ergebnis.Pakete = $sortiert
    $ergebnis.Behalten = @($sortiert | Select-Object -First $Behalten)
    $ergebnis.Geschuetzt = @($aelter | Where-Object { $_.Geschuetzt })
    $ergebnis.Melden = @($aelter | Where-Object { -not $_.Geschuetzt })
    $ergebnis.Unbekannt = @($unbekannt | Sort-Object)
    return $ergebnis
}

# Gibt das Ergebnis von Get-FtpPaketAufbewahrung als Meldung aus (nur Anzeige).
function Write-FtpPaketAufbewahrung($Aufbewahrung) {
    if ($Aufbewahrung.OrdnerFehlt) {
        Write-Host "Aufbewahrung archive/ftp-packages: Ordner fehlt, nichts zu melden."
        return
    }
    $regel = $Aufbewahrung.Regel
    Write-Host "Aufbewahrung archive/ftp-packages: $(@($Aufbewahrung.Pakete).Count) Pakete; die letzten $regel bleiben (docs/ABLAUF.md)."
    if (@($Aufbewahrung.Melden).Count -gt 0) {
        Write-Host "Älter als die letzten $regel und nicht geschützt (nur Meldung, nichts gelöscht oder verschoben):"
        foreach ($paket in $Aufbewahrung.Melden) { Write-Host "  $($paket.Name)" }
        Write-Host "Löschen nur nach Freigabe durch Bernd."
    } else {
        Write-Host "Keine Pakete älter als die letzten $regel zu melden."
    }
    if (@($Aufbewahrung.Geschuetzt).Count -gt 0) {
        Write-Host "Geschützt, nicht gemeldet: $(@($Aufbewahrung.Geschuetzt | ForEach-Object Name) -join ', ')"
    }
    if (@($Aufbewahrung.Unbekannt).Count -gt 0) {
        Write-Host "Hinweis: Ordner ohne Zeitstempel-Namen, nicht bewertet: $($Aufbewahrung.Unbekannt -join ', ')"
    }
}

# Alte FTP-Pakete bleiben wiederherstellbar, werden aber aus dem Upload-Ordner
# entfernt. So kann nicht versehentlich eine frühere ZIP-Datei gewählt werden.
$ftpOutput = Join-Path $projectRoot "output/ftp"
$oldPackages = @(Get-ChildItem -LiteralPath $ftpOutput -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like 'relingit-upload-v*' })
if ($oldPackages.Count -gt 0) {
    $archiveStamp = [datetime]::Now.ToString('yyyyMMdd-HHmmss-fff')
    $packageArchive = Join-Path $projectRoot "archive/ftp-packages/$archiveStamp"
    New-Item -ItemType Directory -Path $packageArchive -Force | Out-Null
    foreach ($oldPackage in $oldPackages) {
        Move-Item -LiteralPath $oldPackage.FullName -Destination $packageArchive
    }
}
# Nur melden (R49): nichts löschen, nichts verschieben.
Write-FtpPaketAufbewahrung (Get-FtpPaketAufbewahrung -ArchivOrdner (Join-Path $projectRoot "archive/ftp-packages"))

& "$PSScriptRoot/build-upload.ps1" -Suffix $Suffix -OhneAudio:$OhneAudio -ArbeitsfassungErlaubt:$ArbeitsfassungErlaubt

if ($istArbeitsfassung) {
    Write-Host "Probelauf fertig: Version $version mit $PageCount Seiten in story/current und als Probepaket, nicht zur Veröffentlichung."
} else {
    Write-Host "OK: Version $version vom $displayDate mit $PageCount Seiten veröffentlicht und paketiert."
}

# Übergabe an den Admin-Bereich. Seit der Entscheidung q15 (06.11.2026) ist
# admin.html mit Supabase der Standardweg für neue Buchfassungen. FTP ist nur
# nötig, wenn sich Dateien aus $ftpPaths oder $otherPublicPaths (unten) ändern.
# Es wird nichts hochgeladen; die Ausgabe ist nur eine Anleitung.

# Vergleicht Zeilen ohne die Werte, die dieses Skript bei jedem Release selbst
# setzt (Rückfallwerte in app.js, Seitenzahl in index.html, Stand in lesen.html).
function ConvertTo-ReleaseNeutralLine([string]$line) {
    $line = $line.TrimEnd("`r")
    $line = $line -replace '(version:\s*")[^"]*(")', '${1}X${2}'
    $line = $line -replace '(date:\s*")[^"]*(")', '${1}X${2}'
    $line = $line -replace '(pageCount:\s*)\d+', '${1}X'
    $line = $line -replace '(data-page-count>)\d+(<)', '${1}X${2}'
    $line = $line -replace '(id="story-release">)Version\s+[^<]+(<)', '${1}X${2}'
    return $line
}

# Wahr, wenn sich eine Datei gegenüber dem Vergleichsstand nur in diesen Werten unterscheidet.
function Test-OnlyReleaseValues([string]$baseline, [string]$path) {
    $removed = [System.Collections.Generic.List[string]]::new()
    $added = [System.Collections.Generic.List[string]]::new()
    foreach ($line in @(& git -c core.quotepath=false diff -U0 --no-color $baseline -- $path)) {
        if ($line -match '^(---|\+\+\+) ' -or $line -match '^\\') { continue }
        if ($line.StartsWith('-')) { $removed.Add((ConvertTo-ReleaseNeutralLine $line.Substring(1))) }
        elseif ($line.StartsWith('+')) { $added.Add((ConvertTo-ReleaseNeutralLine $line.Substring(1))) }
    }
    if ($removed.Count -eq 0 -and $added.Count -eq 0) { return $false }
    return ((@($removed | Sort-Object) -join "`n") -ceq (@($added | Sort-Object) -join "`n"))
}

# Geänderte und neue (noch nicht versionierte) Dateien gegenüber dem Vergleichsstand.
function Get-ChangedPublicFiles([string]$baseline, [string[]]$paths) {
    $changed = @(& git -c core.quotepath=false diff --name-only $baseline -- @paths)
    $changed += @(& git -c core.quotepath=false ls-files --others --exclude-standard -- @paths)
    return @($changed | Where-Object { $_ } | Sort-Object -Unique)
}

Write-Host ""
Write-Host "=== Übergabe an den Admin-Bereich (admin.html, Standardweg) ==="
if ($istArbeitsfassung) { Write-Warning "PROBELAUF, nichts davon ausführen: Das Buch ist noch eine Arbeitsfassung." }
Write-Host "Versionsnummer:    $version"
Write-Host "Angezeigtes Datum: $displayDate"
Write-Host "Seitenzahl:        $PageCount"
Write-Host "HTML-Lesefassung:  $(Join-Path $projectRoot $sourceHtml)"
Write-Host "PDF:               $(Join-Path $projectRoot $sourcePdf)"

$gitCommand = Get-Command git -ErrorAction SilentlyContinue
$baseline = $VergleichMit
if ($gitCommand -and -not $baseline) {
    $baseline = (& git log -1 --format=%H -- $storyHtml 2>$null | Select-Object -First 1)
}
if ($baseline -and $gitCommand) {
    $baselineLabel = (& git log -1 --format='%h %ad %s' --date=short $baseline 2>$null | Select-Object -First 1)
}
if (-not $gitCommand -or -not $baselineLabel) {
    Write-Host "Handout und FTP-Bedarf: nicht ermittelbar (kein Git-Vergleichsstand). Bitte von Hand prüfen."
} else {
    Write-Host "Vergleichsstand:   $baselineLabel"

    $handoutFiles = @("story/current/workshop-handout.html", "story/current/workshop-handout.pdf")
    if ((Get-ChangedPublicFiles $baseline $handoutFiles).Count -gt 0) {
        Write-Host "Handout geändert:  ja. Im Admin-Bereich beide Dateien als Paar auswählen:"
        foreach ($file in $handoutFiles) { Write-Host "                   $(Join-Path $projectRoot $file)" }
    } else {
        Write-Host "Handout geändert:  nein. Im Admin-Bereich kein Handout auswählen."
    }

    # FTP-relevant laut Entscheidung q15.
    # Seit 19.12.2026 auch die statischen Seiten: Sie kommen nur per FTP auf den
    # Webspace und veralten sonst gegenüber der Fassung in Supabase.
    $ftpPaths = @("index.html", "assets/js", "impressum.html", "datenschutz.html", "werkstatt.html", "systemlandschaft.html", "buch.html", "ueber.html", "geschichten", "ringbuch", "sitemap.xml", "llms.txt", "assets/img/buch", "assets/css")
    # Weitere öffentliche Dateien, die ebenfalls nur per FTP auf den Webspace kommen.
    $otherPublicPaths = @(".htaccess", "lesen.html", "anhang.html", "pdf.html", "handout.html", "handout-pdf.html", "admin.html", "assets/img", "assets/video")

    $ftpReasons = @()
    $fallbackOnly = @()
    # Arbeitsdateien des Generators gehen nicht ins Paket (Get-PaketDateien) und lösen keinen Upload aus.
    $arbeitsdateien = @("geschichten/kennungen.txt", "geschichten/teaser.json")
    foreach ($file in (Get-ChangedPublicFiles $baseline $ftpPaths | Where-Object { $_ -notin $arbeitsdateien })) {
        if (Test-OnlyReleaseValues $baseline $file) { $fallbackOnly += $file } else { $ftpReasons += $file }
    }
    $otherChanged = @()
    foreach ($file in (Get-ChangedPublicFiles $baseline $otherPublicPaths)) {
        if (Test-OnlyReleaseValues $baseline $file) { $fallbackOnly += $file } else { $otherChanged += $file }
    }

    if ($ftpReasons.Count -gt 0) {
        Write-Host "FTP-Upload nötig:  ja, geändert: $($ftpReasons -join ', ')"
        Write-Host "                   Paket: output/ftp (siehe oben). Upload erfolgt von Hand."
    } else {
        Write-Host "FTP-Upload nötig:  nein"
    }
    if ($fallbackOnly.Count -gt 0) {
        Write-Host "Nur Rückfallwerte: $($fallbackOnly -join ', ') (Version, Datum, Seitenzahl)."
        Write-Host "                   Die Live-Seite liest diese Werte aus Supabase; ein FTP-Upload hält nur die Rückfallwerte aktuell."
    }
    if ($otherChanged.Count -gt 0) {
        Write-Host "Hinweis:           weitere öffentliche Dateien geändert: $($otherChanged -join ', '). Bitte prüfen, ob sie per FTP hochgeladen werden müssen."
    }
}

# R87: Der Admin-Bereich ist ein eigener Schritt, kein Teil des FTP-Uploads.
# Die Sollwerte für die Upload-Checkliste (docs/vorlagen/UPLOAD-CHECKLISTE.md)
# werden hier aus dem eben veröffentlichten Stand abgeleitet.
Write-Host ""
Write-Host "Supabase:          Ein FTP-Upload ändert story_release und den Speicher story/current NICHT."
Write-Host "                   Nach dem Admin-Bereich prüfen: ./scripts/publish-release.ps1 -NurPruefen (Exit 0)."
Write-Host ""
Write-Host "=== Sollwerte für die Upload-Checkliste ==="
& "$PSScriptRoot/live-pruefen.ps1" -NurSollwerte
if ($LASTEXITCODE -ne 0) {
    Write-Warning "Sollwerte für die Upload-Checkliste nicht ableitbar (live-pruefen.ps1 Exit $LASTEXITCODE). Vor dem Upload klären."
    exit $LASTEXITCODE
}
if ($istArbeitsfassung) { Write-Warning "PROBELAUF, nichts davon ausführen: Paket nicht hochladen, Admin-Bereich nicht ändern." }
