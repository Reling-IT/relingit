# Pester-Tests für scripts/web/build_static_pages.py (statische Seiten für
# Suchmaschinen und Verweise, docs/AUFFINDBARKEIT.md).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Schreibende Fälle laufen nur in einer Kopie unter $TestDrive.

Describe "Statische Seiten (buch.html, geschichten/, sitemap.xml)" {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        $script:Generator = Join-Path $script:RepoRoot "scripts/web/build_static_pages.py"
        . (Join-Path $script:RepoRoot "scripts/gemeinsam.ps1")
        $script:Python = Get-Python3Aufruf
        if (-not $script:Python) { throw "Python 3 wird für scripts/web/build_static_pages.py benötigt." }

        function Invoke-Generator([string]$Wurzel, [switch]$Pruefen) {
            $argumente = @($script:Python.Vorab) + @("-I", $script:Generator, "--root", $Wurzel)
            if ($Pruefen) { $argumente += "--pruefen" }
            $ausgabe = & $script:Python.Befehl @argumente 2>&1
            return @{ Exit = $LASTEXITCODE; Text = (($ausgabe | ForEach-Object { "$_" }) -join "`n") }
        }

        # Kopie der Eingaben und erzeugten Dateien, damit Fehlerfälle das Projekt nicht berühren.
        function New-Kopie([string]$Name) {
            $ziel = Join-Path $TestDrive $Name
            foreach ($relativ in @("story/current/fahrt-zum-kunden.html", "geschichten", "assets/img/buch", "assets/css/buch.css", "buch.html", "ueber.html", "sitemap.xml", "llms.txt", "index.html")) {
                $quelle = Join-Path $script:RepoRoot $relativ
                $zielPfad = Join-Path $ziel $relativ
                New-Item -ItemType Directory -Path (Split-Path -Parent $zielPfad) -Force | Out-Null
                Copy-Item -LiteralPath $quelle -Destination $zielPfad -Recurse -Force
            }
            return $ziel
        }
    }

    It "ist im echten Projekt vorhanden und passt zur Buchfassung" {
        if (-not (Test-Path -LiteralPath $script:Generator -PathType Leaf)) { throw "Generator fehlt: scripts/web/build_static_pages.py" }
        $ergebnis = Invoke-Generator -Wurzel $script:RepoRoot -Pruefen
        if ($ergebnis.Exit -ne 0) { throw "Statische Seiten veraltet:`n$($ergebnis.Text)" }
    }

    It "bindet buch.css mit einer Kennung aus dem Inhalt ein, damit nach einem Upload keine alte Gestaltung bleibt" {
        function Get-Kennungen([string]$Wurzel) {
            $seiten = @("buch.html", "ueber.html") + @(Get-ChildItem -LiteralPath (Join-Path $Wurzel "geschichten") -Filter "*.html" | ForEach-Object { "geschichten/$($_.Name)" })
            foreach ($seite in $seiten) {
                $html = Get-Content -Raw -LiteralPath (Join-Path $Wurzel $seite) -Encoding utf8
                $treffer = [regex]::Match($html, '<link rel="stylesheet" href="(?:\.\./)?assets/css/buch\.css\?v=(?<v>[0-9a-f]{8})">')
                if (-not $treffer.Success) { throw "$seite bindet buch.css ohne Kennung ein." }
                $treffer.Groups["v"].Value
            }
        }
        $vorher = @(Get-Kennungen $script:RepoRoot | Sort-Object -Unique)
        if ($vorher.Count -ne 1) { throw "Eine gemeinsame Kennung erwartet, gefunden: $($vorher -join ', ')" }
        $kopie = New-Kopie "kennung-css"
        $buchPfad = Join-Path $kopie "story/current/fahrt-zum-kunden.html"
        $text = [System.IO.File]::ReadAllText($buchPfad)
        [System.IO.File]::WriteAllText($buchPfad, ([regex]"</style>").Replace($text, "/* Probe */</style>", 1))
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 0) { throw "Generator scheitert an der Kopie:`n$($ergebnis.Text)" }
        $nachher = @(Get-Kennungen $kopie | Sort-Object -Unique)
        if ($nachher.Count -ne 1 -or $nachher[0] -eq $vorher[0]) { throw "Kennung folgt einer geänderten Gestaltung nicht: $($nachher -join ', ')" }
    }

    It "bricht lange Wörter und die Versionstabelle bis 480 px um (WCAG 1.4.10)" {
        $css = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "assets/css/buch.css") -Encoding utf8
        $regel = [regex]::Match($css, '@media \(max-width:480px\)\{(?:[^{}]*\{[^{}]*\})+\s*\}').Value
        if (-not $regel) { throw "buch.css ohne Regeln für Breiten bis 480 px." }
        if ($regel -notmatch '\.wrap\{overflow-wrap:break-word\}') { throw "Lange Wörter im Fließtext brechen nicht um." }
        foreach ($stelle in @(".voice .say", ".draftitem", ".vtable td:last-child")) {
            if ($regel -notmatch ([regex]::Escape($stelle) + '[^{}]*\{overflow-wrap:anywhere')) { throw "Kein Umbruch bis 480 px für: $stelle" }
        }
    }

    It "hat für jede Kennung eine Seite mit Beschreibung, kanonischer Adresse und Eintrag in der Sitemap" {
        $kennungen = @(Get-Content -LiteralPath (Join-Path $script:RepoRoot "geschichten/kennungen.txt") -Encoding utf8 |
            Where-Object { $_ -and -not $_.StartsWith("#") })
        if ($kennungen.Count -lt 30) { throw "Zu wenige Kennungen: $($kennungen.Count)" }
        $sitemap = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "sitemap.xml") -Encoding utf8
        foreach ($kennung in $kennungen) {
            $seite = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "geschichten/$kennung.html") -Encoding utf8
            $adresse = "https://berndmarnau.de/relingit/geschichten/$kennung.html"
            if ($seite -notmatch [regex]::Escape("<link rel=""canonical"" href=""$adresse"">")) { throw "Kanonische Adresse fehlt: $kennung" }
            if ($seite -notmatch '<meta name="description" content="[^"]{40,}">') { throw "Beschreibung fehlt oder ist zu kurz: $kennung" }
            if ($sitemap -notmatch [regex]::Escape("<loc>$adresse</loc>")) { throw "Sitemap ohne $kennung" }
        }
    }

    It "nennt den Zusatz frei erfunden nur auf Geschichten, nicht auf Seiten zu realem Bezug und Anhang" {
        $geschichten = 0; $sachseiten = 0
        foreach ($datei in Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot "geschichten") -Filter "*.html" | Where-Object Name -ne "index.html") {
            $seite = Get-Content -Raw -LiteralPath $datei.FullName -Encoding utf8
            $kopf = [regex]::Match($seite, '<p class="statisch-kopf">[^<]*</p>').Value
            if (-not $kopf) { throw "Kopfzeile fehlt: $($datei.Name)" }
            if ($seite -match '<h1 class="statisch-kopf">[^<]*· Die Geschichten</h1>') {
                $geschichten++
                if ($kopf -notmatch 'frei erfunden') { throw "Geschichte ohne den Zusatz frei erfunden: $($datei.Name)" }
            } else {
                $sachseiten++
                if ($kopf -match 'frei erfunden') { throw "Sachseite mit dem Zusatz frei erfunden: $($datei.Name)" }
            }
        }
        if ($geschichten -lt 20 -or $sachseiten -lt 10) { throw "Unerwartete Aufteilung: $geschichten Geschichten, $sachseiten Sachseiten" }
    }

    It "liefert den Buchtext ohne JavaScript und ohne eingebettete Bilder" {
        $buch = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "buch.html") -Encoding utf8
        if ($buch -match 'src\s*=\s*"data:') { throw "buch.html enthält noch eingebettete Bilder." }
        if ($buch -match '<script(?![^>]*application/ld\+json)') { throw "buch.html enthält ausführbares JavaScript." }
        foreach ($stelle in @("Kaffeeecke", "Die veralteten Daten", "Versionshistorie")) {
            if ($buch -notmatch [regex]::Escape($stelle)) { throw "Buchtext unvollständig, fehlt: $stelle" }
        }
    }

    It "beantwortet auf ueber.html die Frage, worum es geht, mit Figuren, Film und Podcast" {
        $ueber = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "ueber.html") -Encoding utf8
        foreach ($stelle in @("Worum geht es bei Reling IT (relingit)?", "frei erfundener Kurzgeschichten", "Workshops zu KI im Arbeitsalltag",
                              "Ist Reling IT eine echte Firma?", '"@type": "FAQPage"', '"@type": "PodcastEpisode"', '"@type": "VideoObject"',
                              "Petra Reling", "Mira Solken", "Nora Yildiz")) {
            if ($ueber -notmatch [regex]::Escape($stelle)) { throw "ueber.html ohne: $stelle" }
        }
        $sitemap = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "sitemap.xml") -Encoding utf8
        if ($sitemap -notmatch [regex]::Escape("<loc>https://berndmarnau.de/relingit/ueber.html</loc>")) { throw "Sitemap ohne ueber.html" }
    }

    It "bleibt mit CRLF-Zeilenenden (Windows, core.autocrlf) gleich" {
        $kopie = New-Kopie "crlf"
        foreach ($relativ in @("assets/css/buch.css", "buch.html", "geschichten/umweg.html", "geschichten/teaser.json", "llms.txt", "sitemap.xml")) {
            $pfad = Join-Path $kopie $relativ
            $text = [System.IO.File]::ReadAllText($pfad).Replace("`r`n", "`n").Replace("`n", "`r`n")
            [System.IO.File]::WriteAllText($pfad, $text, (New-Object System.Text.UTF8Encoding($false)))
        }
        $buchPfad = Join-Path $kopie "story/current/fahrt-zum-kunden.html"
        [System.IO.File]::WriteAllText($buchPfad, [System.IO.File]::ReadAllText($buchPfad).Replace("`r`n", "`n").Replace("`n", "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
        $ergebnis = Invoke-Generator -Wurzel $kopie -Pruefen
        if ($ergebnis.Exit -ne 0) { throw "Mit CRLF nicht gleich:`n$($ergebnis.Text)" }
    }

    It "hält die erzeugten Dateien in .gitattributes auf LF" {
        $attribute = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot ".gitattributes") -Encoding utf8
        foreach ($muster in @("buch.html text eol=lf", "ueber.html text eol=lf", "assets/css/buch.css text eol=lf", "geschichten/* text eol=lf")) {
            if ($attribute -notmatch [regex]::Escape($muster)) { throw ".gitattributes ohne: $muster" }
        }
    }

    It "führt die erzeugten Seiten in der gemeinsamen Paketliste für FTP-Paket und Vorschau" {
        . (Join-Path $script:RepoRoot "scripts/gemeinsam.ps1")
        $liste = @(Get-PaketDateien -Projekt $script:RepoRoot)
        $erwartet = @("buch.html", "ueber.html", "llms.txt", "sitemap.xml", "assets/css/buch.css", "geschichten/index.html") +
            @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot "geschichten") -Filter "*.html" | ForEach-Object { "geschichten/$($_.Name)" }) +
            @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot "assets/img/buch") -File | ForEach-Object { "assets/img/buch/$($_.Name)" })
        $fehlt = @($erwartet | Where-Object { $_ -notin $liste })
        if ($fehlt.Count -gt 0) { throw "Paketliste ohne: $($fehlt -join ', ')" }
        foreach ($arbeitsdatei in @("geschichten/kennungen.txt", "geschichten/teaser.json")) {
            if ($arbeitsdatei -in $liste) { throw "Arbeitsdatei in der Paketliste: $arbeitsdatei" }
        }
        $vorschau = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "scripts/vorschau.ps1") -Encoding utf8
        if ($vorschau -notmatch 'Get-PaketDateien') { throw "vorschau.ps1 nutzt die gemeinsame Paketliste nicht." }
    }

    It "prüft eine neue Buchfassung mit --nur-kennungen, ohne etwas zu schreiben" {
        $kopie = New-Kopie "nur-kennungen"
        $neu = Join-Path $kopie "source/fahrt-zum-kunden.html"
        New-Item -ItemType Directory -Path (Split-Path -Parent $neu) -Force | Out-Null
        $text = [System.IO.File]::ReadAllText((Join-Path $kopie "story/current/fahrt-zum-kunden.html"))
        [System.IO.File]::WriteAllText($neu, $text.Replace('id="kap-n8n"', 'id="kap-n8n-weg"'))
        $vorher = (Get-FileHash -LiteralPath (Join-Path $kopie "geschichten/n8n.html")).Hash
        $argumente = @($script:Python.Vorab) + @("-I", $script:Generator, "--root", $kopie, "--quelle", "source/fahrt-zum-kunden.html", "--nur-kennungen")
        $ausgabe = (& $script:Python.Befehl @argumente 2>&1 | ForEach-Object { "$_" }) -join "`n"
        if ($LASTEXITCODE -ne 1 -or $ausgabe -notmatch 'geschichten/n8n\.html') { throw "Erwartet Abbruch wegen n8n, erhalten Exit $($LASTEXITCODE):`n$ausgabe" }
        if ((Get-FileHash -LiteralPath (Join-Path $kopie "geschichten/n8n.html")).Hash -ne $vorher) { throw "--nur-kennungen hat geschrieben." }
    }

    It "bricht ab, wenn ein Kapitel keine ID hat" {
        $kopie = New-Kopie "ohne-id"
        $buchPfad = Join-Path $kopie "story/current/fahrt-zum-kunden.html"
        $text = [System.IO.File]::ReadAllText($buchPfad)
        [System.IO.File]::WriteAllText($buchPfad, $text.Replace('<h2 id="kap-umweg">', '<h2>'))
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 1 -or $ergebnis.Text -notmatch 'Abschnitt ohne feste ID') { throw "Erwartet Abbruch wegen fehlender ID, erhalten Exit $($ergebnis.Exit):`n$($ergebnis.Text)" }
    }

    It "bricht ab, wenn eine veröffentlichte Kennung entfällt" {
        $kopie = New-Kopie "kennung-entfaellt"
        $buchPfad = Join-Path $kopie "story/current/fahrt-zum-kunden.html"
        $text = [System.IO.File]::ReadAllText($buchPfad)
        [System.IO.File]::WriteAllText($buchPfad, $text.Replace('id="kap-umweg"', 'id="kap-umweg-neu"'))
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 1 -or $ergebnis.Text -notmatch 'Kennung entfallen.*geschichten/umweg\.html') { throw "Erwartet Abbruch wegen entfallener Kennung, erhalten Exit $($ergebnis.Exit):`n$($ergebnis.Text)" }
    }

    It "meldet beim Prüfen eine veraltete Einzelseite" {
        $kopie = New-Kopie "veraltet"
        Add-Content -LiteralPath (Join-Path $kopie "geschichten/umweg.html") -Value "<!-- von Hand geändert -->"
        $ergebnis = Invoke-Generator -Wurzel $kopie -Pruefen
        if ($ergebnis.Exit -ne 1 -or $ergebnis.Text -notmatch 'veraltet: geschichten/umweg\.html') { throw "Erwartet Befund 'veraltet', erhalten Exit $($ergebnis.Exit):`n$($ergebnis.Text)" }
    }

    # Die folgenden Tests hängen nicht von den Daten der eingecheckten Sitemap ab,
    # denn die unterscheiden sich künftig je Seite.
    It "behält das Änderungsdatum in der Sitemap, solange sich der Inhalt einer Seite nicht ändert" {
        $kopie = New-Kopie "lastmod"
        $buchPfad = Join-Path $kopie "story/current/fahrt-zum-kunden.html"
        $sitemapPfad = Join-Path $kopie "sitemap.xml"
        function Get-Lastmod([string]$Pfad) {
            return [regex]::Match([System.IO.File]::ReadAllText($sitemapPfad), "<loc>https://berndmarnau\.de/relingit/$([regex]::Escape($Pfad))</loc><lastmod>([^<]+)</lastmod>").Groups[1].Value
        }
        # Ausgangsstand mit gemischten Daten.
        $sitemap = [System.IO.File]::ReadAllText($sitemapPfad) -replace '<lastmod>[^<]+</lastmod>', '<lastmod>2020-01-01</lastmod>'
        $sitemap = $sitemap -replace '(/geschichten/ankunft\.html</loc><lastmod>)[^<]+', '${1}2021-05-06'
        [System.IO.File]::WriteAllText($sitemapPfad, $sitemap)

        # Nur Version und Datum im Deckblatt: alle erzeugten Seiten behalten ihr Datum.
        $text = [System.IO.File]::ReadAllText($buchPfad)
        $deckblatt = [regex]::Match($text, '<div\s+class="cover-meta">[\s\S]*?</div>').Value
        $neuesDeckblatt = $deckblatt -replace 'Version\s+\d+\.\d+', 'Version 9.98' -replace '\d{2}\.\d{2}\.\d{4}', '02.01.2090'
        $text = $text.Replace($deckblatt, $neuesDeckblatt)
        [System.IO.File]::WriteAllText($buchPfad, $text)
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 0) { throw $ergebnis.Text }
        foreach ($pfad in @("geschichten/umweg.html", "geschichten/index.html", "buch.html", "ueber.html")) {
            if ((Get-Lastmod $pfad) -ne "2020-01-01") { throw "Unverändert, aber neues Datum: $pfad $(Get-Lastmod $pfad)" }
        }
        if ((Get-Lastmod "geschichten/ankunft.html") -ne "2021-05-06") { throw "ankunft.html: $(Get-Lastmod 'geschichten/ankunft.html')" }
        # Nicht erzeugte Adressen haben keinen Vergleichsstand und tragen das Buchdatum.
        if ((Get-Lastmod "story/current/geschichte.pdf") -ne "2090-01-02") { throw "PDF: $(Get-Lastmod 'story/current/geschichte.pdf')" }

        # Eine Geschichte geändert: nur sie und die Seiten, die ihren Text enthalten.
        $stelle = [regex]::Match($text, '<h2 id="kap-umweg">[\s\S]*?<p>')
        $text = $text.Insert($stelle.Index + $stelle.Length, "Ein neuer Satz. ")
        [System.IO.File]::WriteAllText($buchPfad, $text)
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 0) { throw $ergebnis.Text }
        foreach ($pfad in @("geschichten/umweg.html", "buch.html")) {
            if ((Get-Lastmod $pfad) -ne "2090-01-02") { throw "Geändert, aber altes Datum: $pfad" }
        }
        if ((Get-Lastmod "geschichten/ankunft.html") -ne "2021-05-06") { throw "Nachbarseite hat ein neues Datum." }

        # Zweiter Lauf: gleiches Ergebnis, und die Prüfung ist grün.
        $vorher = (Get-FileHash -LiteralPath $sitemapPfad).Hash
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 0 -or (Get-FileHash -LiteralPath $sitemapPfad).Hash -ne $vorher) { throw "Zweiter Lauf ändert die Sitemap." }
        $ergebnis = Invoke-Generator -Wurzel $kopie -Pruefen
        if ($ergebnis.Exit -ne 0) { throw "Prüfung nach zwei Läufen rot:`n$($ergebnis.Text)" }
    }

    It "setzt das Tagesdatum, wenn sich eine Seite ohne neues Buchdatum ändert" {
        $kopie = New-Kopie "lastmod-korrektur"
        $buchPfad = Join-Path $kopie "story/current/fahrt-zum-kunden.html"
        $sitemapPfad = Join-Path $kopie "sitemap.xml"
        $text = [System.IO.File]::ReadAllText($buchPfad)
        $deckblatt = [regex]::Match($text, '<div\s+class="cover-meta">[\s\S]*?</div>').Value
        $text = $text.Replace($deckblatt, ($deckblatt -replace '\d{2}\.\d{2}\.\d{4}', '03.02.2020'))
        $sitemap = [System.IO.File]::ReadAllText($sitemapPfad) -replace '<lastmod>[^<]+</lastmod>', '<lastmod>2020-02-03</lastmod>'
        # „umweg“ blieb in der letzten Fassung gleich und ist daher älter als das Buchdatum.
        $sitemap = $sitemap -replace '(/geschichten/umweg\.html</loc><lastmod>)[^<]+', '${1}2019-12-01'
        [System.IO.File]::WriteAllText($sitemapPfad, $sitemap)
        $stelle = [regex]::Match($text, '<h2 id="kap-umweg">[\s\S]*?<p>')
        [System.IO.File]::WriteAllText($buchPfad, $text.Insert($stelle.Index + $stelle.Length, "Eine Korrektur. "))
        $tage = @((Get-Date).ToString("yyyy-MM-dd"))
        $ergebnis = Invoke-Generator -Wurzel $kopie
        $tage += (Get-Date).ToString("yyyy-MM-dd")
        if ($ergebnis.Exit -ne 0) { throw $ergebnis.Text }
        $neu = [System.IO.File]::ReadAllText($sitemapPfad)
        foreach ($seite in @("geschichten/umweg.html", "buch.html")) {
            $datum = [regex]::Match($neu, "/relingit/$([regex]::Escape($seite))</loc><lastmod>([^<]+)<").Groups[1].Value
            if ($datum -notin $tage) { throw "${seite}: $datum statt Tagesdatum." }
        }
        if (-not $neu.Contains("/geschichten/ankunft.html</loc><lastmod>2020-02-03<")) { throw "Unveränderte Seite hat ein neues Datum." }
        $ergebnis = Invoke-Generator -Wurzel $kopie -Pruefen
        if ($ergebnis.Exit -ne 0) { throw "Prüfung rot:`n$($ergebnis.Text)" }
    }

    It "setzt für neue Seiten und ungültige Daten das Buchdatum und übernimmt entfallene Adressen nicht" {
        $kopie = New-Kopie "lastmod-neu"
        $sitemapPfad = Join-Path $kopie "sitemap.xml"
        $deckblatt = [regex]::Match([System.IO.File]::ReadAllText((Join-Path $kopie "story/current/fahrt-zum-kunden.html")), '<div\s+class="cover-meta">[\s\S]*?</div>').Value
        $d = [regex]::Match($deckblatt, '(\d{2})\.(\d{2})\.(\d{4})')
        $buchdatum = "$($d.Groups[3].Value)-$($d.Groups[2].Value)-$($d.Groups[1].Value)"
        # „umweg“ fehlt (neu), dazu eine entfallene Adresse, ein Datum weit in der
        # Zukunft und eines, das es nicht gibt.
        $sitemap = [System.IO.File]::ReadAllText($sitemapPfad) -replace '<lastmod>[^<]+</lastmod>', '<lastmod>2020-01-01</lastmod>'
        $sitemap = $sitemap -replace '(?m)^.*/geschichten/umweg\.html<.*\r?\n', ''
        $sitemap = $sitemap -replace '(/geschichten/ankunft\.html</loc><lastmod>)[^<]+', '${1}2099-01-01'
        $sitemap = $sitemap -replace '(/geschichten/n8n\.html</loc><lastmod>)[^<]+', '${1}2020-99-00'
        $sitemap = $sitemap.Replace('</urlset>', "  <url><loc>https://berndmarnau.de/relingit/geschichten/entfallen.html</loc><lastmod>2020-01-01</lastmod></url>`n</urlset>")
        [System.IO.File]::WriteAllText($sitemapPfad, $sitemap)
        $ergebnis = Invoke-Generator -Wurzel $kopie -Pruefen
        if ($ergebnis.Exit -ne 1 -or $ergebnis.Text -notmatch 'veraltet: sitemap\.xml') { throw "Prüfung muss die Sitemap melden: Exit $($ergebnis.Exit)`n$($ergebnis.Text)" }
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 0) { throw $ergebnis.Text }
        $neu = [System.IO.File]::ReadAllText($sitemapPfad)
        if ($neu -match 'entfallen\.html') { throw "Entfallene Adresse übernommen." }
        foreach ($erwartet in @("umweg.html</loc><lastmod>$buchdatum<", "ankunft.html</loc><lastmod>$buchdatum<", "n8n.html</loc><lastmod>$buchdatum<", "kaffeeecke.html</loc><lastmod>2020-01-01<")) {
            if (-not $neu.Contains($erwartet)) { throw "Fehlt in der Sitemap: $erwartet" }
        }
    }

    It "lehnt einen Kurztext ohne passende Geschichte ab" {
        $kopie = New-Kopie "teaser-unbekannt"
        $teaserPfad = Join-Path $kopie "geschichten/teaser.json"
        $teaser = [System.IO.File]::ReadAllText($teaserPfad)
        [System.IO.File]::WriteAllText($teaserPfad, $teaser.Replace('"kaffeeecke":', '"kaffeeeke":'))
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 1 -or $ergebnis.Text -notmatch 'Teaser ohne Geschichte.*kaffeeeke') { throw "Erwartet Abbruch wegen unbekanntem Kurztext, erhalten Exit $($ergebnis.Exit):`n$($ergebnis.Text)" }
    }
}
