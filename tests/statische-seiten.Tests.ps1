# Pester-Tests für scripts/web/build_static_pages.py (statische Seiten für
# Suchmaschinen und Verweise, docs/AUFFINDBARKEIT.md).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Schreibende Fälle laufen nur in einer Kopie unter $TestDrive.

Describe "Statische Seiten (buch.html, geschichten/, sitemap.xml)" {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        $script:Generator = Join-Path $script:RepoRoot "scripts/web/build_static_pages.py"
        $script:Python = $null
        foreach ($kandidat in @(@("python3"), @("python"), @("py", "-3"))) {
            $befehl = Get-Command $kandidat[0] -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $befehl) { continue }
            $vorab = @($kandidat | Select-Object -Skip 1)
            $ausgabe = & $befehl.Source @vorab --version 2>&1
            if ($LASTEXITCODE -eq 0 -and "$ausgabe" -match 'Python 3\.') { $script:Python = @{ Befehl = $befehl.Source; Vorab = $vorab }; break }
        }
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

    It "lehnt einen Kurztext ohne passende Geschichte ab" {
        $kopie = New-Kopie "teaser-unbekannt"
        $teaserPfad = Join-Path $kopie "geschichten/teaser.json"
        $teaser = [System.IO.File]::ReadAllText($teaserPfad)
        [System.IO.File]::WriteAllText($teaserPfad, $teaser.Replace('"kaffeeecke":', '"kaffeeeke":'))
        $ergebnis = Invoke-Generator -Wurzel $kopie
        if ($ergebnis.Exit -ne 1 -or $ergebnis.Text -notmatch 'Teaser ohne Geschichte.*kaffeeeke') { throw "Erwartet Abbruch wegen unbekanntem Kurztext, erhalten Exit $($ergebnis.Exit):`n$($ergebnis.Text)" }
    }
}
