# Pester-Tests für die Systemlandschaft für Leser (systemlandschaft.html): Stationen,
# Weg der Nachricht, Abgrenzung (Rollen statt Namen, Ausblick erkennbar) und
# Aufnahme in Paketliste, Sitemap, llms.txt und FTP-Pfade.
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Nur lesend; es wird nichts geschrieben.

Describe 'Systemlandschaft für Leser (systemlandschaft.html)' {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        function Read-Datei([string]$Pfad) { Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot $Pfad) -Encoding utf8 }
        $script:Seite = Read-Datei 'systemlandschaft.html'
    }

    It 'erklärt jede Station der Karte' {
        $karte = [regex]::Match($script:Seite, '<div class="szene karte" id="karte">[\s\S]*?</div>').Value
        $ziele = @([regex]::Matches($karte, 'href="#([a-z]+)"') | ForEach-Object { $_.Groups[1].Value })
        if ($ziele.Count -ne 7) { throw "7 Stationen erwartet, gefunden $($ziele.Count)." }
        foreach ($ziel in $ziele) {
            if (-not $script:Seite.Contains("<article id=`"$ziel`">")) { throw "Erklärung fehlt: $ziel" }
        }
        foreach ($weg in [regex]::Matches($karte, 'data-weg="([^"]+)"')) {
            foreach ($id in $weg.Groups[1].Value.Split(' ')) { if ($id -notin $ziele) { throw "Weg zu unbekannter Station: $id" } }
        }
    }

    It 'nennt in den sechs Schritten nur vorhandene Stationen und Wege' {
        $schritte = @([regex]::Matches($script:Seite, '<li data-aktiv="([^"]+)"[^>]*data-marken="([^"]+)"'))
        if ($schritte.Count -ne 6) { throw "6 Schritte erwartet, gefunden $($schritte.Count)." }
        foreach ($schritt in $schritte) {
            $ids = @($schritt.Groups[1].Value.Split(' ')) + @($schritt.Groups[2].Value.Split(' ') | ForEach-Object { $_.Split(':')[0] })
            foreach ($id in $ids) {
                $ziel = if ($id.StartsWith('p-')) { $id } else { "f-$id" }
                if (-not $script:Seite.Contains("id=`"$ziel`"")) { throw "Schritt nennt unbekanntes Ziel: $ziel" }
            }
        }
    }

    It 'zitiert die Geschichte „Die veralteten Daten“ wörtlich' {
        $geschichte = [Net.WebUtility]::HtmlDecode((Read-Datei 'geschichten/veraltete-daten.html'))
        foreach ($zitat in @('Der Switch? Den hat Reiner am Dienstag getauscht', 'An Team veröffentlichen', 'Veröffentlichungsstand prüfen', 'Das ist keine Reiner-Frage', 'das ist eine Haus-Frage')) {
            if (-not $script:Seite.Contains($zitat)) { throw "Zitat fehlt auf der Seite: $zitat" }
            if (-not $geschichte.Contains($zitat)) { throw "Zitat steht nicht mehr in der Geschichte: $zitat" }
        }
    }

    It 'kennzeichnet Ausblick und KI-Bild und nennt keine privaten Ablagen' {
        foreach ($stelle in @('<li class="geplant">geplant</li>', 'ein Ziel, keine Zusage', 'Das Hintergrundbild ist KI-generiert')) {
            if (-not $script:Seite.Contains($stelle)) { throw "systemlandschaft.html ohne: $stelle" }
        }
        # Die Adresse der Website enthält den Domainnamen; sie ist kein Personenname.
        $text = $script:Seite.Replace('https://berndmarnau.de/', '')
        foreach ($verboten in @('Bernd', 'Marnau', 'relingit-intern', 'github.com/bmarnau', 'Dropbox', 'Supabase', 'NinjaOne', 'TDF-NSI')) {
            if ($text -match [regex]::Escape($verboten)) { throw "systemlandschaft.html nennt: $verboten" }
        }
    }

    It 'lädt Skript, Gestaltung und Bilder nur aus dem eigenen Projekt' {
        foreach ($treffer in [regex]::Matches($script:Seite, '(?:src|<link rel="(?:icon|stylesheet)" href)="([^"]+)"')) {
            $pfad = $treffer.Groups[1].Value -replace '\?v=[\w-]+$'
            if (-not (Test-Path -LiteralPath (Join-Path $script:RepoRoot $pfad) -PathType Leaf)) { throw "Datei fehlt oder ist extern: $pfad" }
        }
        if ($script:Seite -match '<script(?![^>]*\bsrc=)' -or $script:Seite -match '\son[a-z]+="') { throw 'JavaScript im HTML, die CSP blockiert es.' }
    }

    It 'lässt die gewählte Station unter der Maus golden' {
        # Dunkle Schrift auf dem dunklen Blau der Hover-Regel ist schlecht lesbar (Kontrast 2,35 zu 1).
        $css = [regex]::Replace((Read-Datei 'assets/css/systemlandschaft.css'), '/\*[\s\S]*?\*/', '')
        $hover = @([regex]::Matches($css, '([^{}]*\.station[^{}]*:hover[^{}]*)\{') | ForEach-Object { $_.Groups[1].Value.Trim() })
        if ($hover.Count -eq 0) { throw 'Keine Hover-Regel für Stationen gefunden.' }
        foreach ($regel in $hover) {
            if (-not $regel.Contains(':not(.gewaehlt, .aktiv)')) { throw "Hover-Regel übersteuert die gewählte Station: $regel" }
        }
    }

    It 'ist vom Anhang verlinkt und steht in Paketliste, FTP-Pfaden, Sitemap und llms.txt' {
        if (-not (Read-Datei 'anhang.html').Contains('href="systemlandschaft.html"')) { throw 'anhang.html verlinkt die Seite nicht.' }
        . (Join-Path $script:RepoRoot 'scripts/gemeinsam.ps1')
        $paket = @(Get-PaketDateien -Projekt $script:RepoRoot)
        $bilder = @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot 'assets/img/landschaft') -File | ForEach-Object { "assets/img/landschaft/$($_.Name)" })
        foreach ($datei in @('systemlandschaft.html', 'assets/css/systemlandschaft.css', 'assets/js/systemlandschaft.js') + $bilder) {
            if ($datei -notin $paket) { throw "Paketliste ohne $datei" }
        }
        $ftp = [regex]::Match((Read-Datei 'scripts/publish-release.ps1'), '\$ftpPaths = @\(([^)]*)\)').Groups[1].Value
        if (-not $ftp.Contains('"systemlandschaft.html"')) { throw 'FTP-Pfade ohne systemlandschaft.html.' }
        foreach ($liste in @('sitemap.xml', 'llms.txt')) {
            if (-not (Read-Datei $liste).Contains('https://berndmarnau.de/relingit/systemlandschaft.html')) { throw "$liste ohne systemlandschaft.html." }
        }
    }
}
