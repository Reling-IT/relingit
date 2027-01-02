# Pester-Tests für die Seite „Aus der Werkstatt“ (werkstatt.html): Inhalt,
# Rollen statt Namen (TP-09), Menüpunkt und Teaser auf der Startseite sowie
# Aufnahme in Paketliste, Sitemap und llms.txt.
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Nur lesend; es wird nichts geschrieben.

Describe 'Seite Aus der Werkstatt (werkstatt.html)' {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        $script:Seite = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'werkstatt.html') -Encoding utf8
        $script:Start = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'index.html') -Encoding utf8
    }

    It 'erzählt die sechs Schritte in der richtigen Reihenfolge' {
        $schritte = @('1 · Die Idee', '2 · Der Plan', '3 · Der Entwurf mit KI', '4 · Die Prüfung', '5 · Die Freigabe', '6 · Git als Gedächtnis')
        $letzte = -1
        foreach ($schritt in $schritte) {
            $stelle = $script:Seite.IndexOf($schritt)
            if ($stelle -lt 0) { throw "Schritt fehlt: $schritt" }
            if ($stelle -le $letzte) { throw "Schritt steht an falscher Stelle: $schritt" }
            $letzte = $stelle
        }
    }

    It 'hat kanonische Adresse, Beschreibung und kein ausführbares JavaScript' {
        if ($script:Seite -notmatch [regex]::Escape('<link rel="canonical" href="https://berndmarnau.de/relingit/werkstatt.html">')) { throw 'Kanonische Adresse fehlt.' }
        if ($script:Seite -notmatch '<meta name="description" content="[^"]{80,}">') { throw 'Beschreibung fehlt oder ist zu kurz.' }
        if ($script:Seite -match '<script(?![^>]*application/ld\+json)') { throw 'werkstatt.html enthält ausführbares JavaScript.' }
        if ($script:Seite -notmatch '"@type": "FAQPage"') { throw 'Strukturierte Fragen (FAQPage) fehlen.' }
    }

    It 'nennt nur Rollen und keine privaten Ablagen (TP-09)' {
        if ($script:Seite -notmatch 'der Autor') { throw 'Rolle Autor fehlt.' }
        # Die Adresse der Website enthält den Domainnamen; sie ist kein Personenname.
        $text = $script:Seite.Replace('https://berndmarnau.de/', '')
        foreach ($verboten in @('Bernd', 'Marnau', 'relingit-intern', 'github.com/bmarnau', 'bmarnau-standards', 'Dropbox', 'Supabase', 'admin.html', 'FTP')) {
            if ($text -match [regex]::Escape($verboten)) { throw "werkstatt.html nennt: $verboten" }
        }
    }

    It 'nennt die Tore wie docs/FREIGABE.md und die Standards mit Kürzel und Namen' {
        foreach ($stelle in @('acht Freigabetore', 'Eine KI darf diese Tore nicht selbst setzen', 'ADG, AI Development Governance', 'TDF, Technical Documentation Framework')) {
            if ($script:Seite -notmatch [regex]::Escape($stelle)) { throw "werkstatt.html ohne: $stelle" }
        }
        $freigabe = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'docs/FREIGABE.md') -Encoding utf8
        if ($freigabe -notmatch '\| G8 \| Freigabe Bernd \| nein \|') { throw 'docs/FREIGABE.md: G8 hat sich geändert, Werkstatt-Text prüfen.' }
    }

    It 'hat auf der Startseite einen Menüpunkt und einen Teaser' {
        $nav = [regex]::Match($script:Start, '<nav aria-label="Hauptnavigation">[\s\S]*?</nav>').Value
        if ($nav -notmatch [regex]::Escape('<a href="werkstatt.html">Werkstatt</a>')) { throw 'Menüpunkt Werkstatt fehlt in der Hauptnavigation.' }
        $teaser = [regex]::Match($script:Start, '<section class="companion" id="werkstatt"[\s\S]*?</section>').Value
        if (-not $teaser) { throw 'Teaser-Abschnitt id="werkstatt" fehlt.' }
        if ($teaser -notmatch [regex]::Escape('href="werkstatt.html"')) { throw 'Teaser verlinkt werkstatt.html nicht.' }
    }

    It 'zeigt die Hauptnavigation auch auf schmalen Bildschirmen (R81)' {
        $css = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'assets/css/styles.css') -Encoding utf8
        if ($css -match '\.site-header nav\s*\{[^}]*display:\s*none') { throw 'styles.css blendet die Hauptnavigation aus.' }
        if ($css -notmatch '\.site-header nav a\s*\{[^}]*min-height:\s*44px') { throw 'Tippfläche der Menüpunkte unter 44 px.' }
        if ($css -notmatch '\.site-header nav\s*\{[^}]*flex-wrap:\s*wrap') { throw 'Hauptnavigation bricht auf schmalen Bildschirmen nicht um.' }
    }

    It 'lässt breite Tabellen im eigenen Bereich scrollen, per Tastatur erreichbar (WCAG 1.4.10)' {
        $bereiche = [regex]::Matches($script:Seite, '<div class="tabellenbereich"[^>]*>\s*<table>')
        $tabellen = [regex]::Matches($script:Seite, '<table\b')
        if ($tabellen.Count -eq 0) { throw 'werkstatt.html ohne Tabelle.' }
        if ($bereiche.Count -ne $tabellen.Count) { throw "Tabellen: $($tabellen.Count), davon im Bereich tabellenbereich: $($bereiche.Count)" }
        foreach ($bereich in $bereiche) {
            foreach ($merkmal in @('role="region"', 'tabindex="0"', 'aria-label="[^"]+"')) {
                if ($bereich.Value -notmatch $merkmal) { throw "Tabellenbereich ohne $merkmal" }
            }
        }
        $css = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'assets/css/legal.css') -Encoding utf8
        if ($css -notmatch '@media \(max-width: 480px\)\s*\{\s*\.tabellenbereich\s*\{[^}]*overflow-x:\s*auto') { throw 'legal.css: Tabellenbereich scrollt nicht seitlich.' }
        if ($css -notmatch '\.tabellenbereich:focus-visible\s*\{[^}]*outline:\s*3px solid') { throw 'legal.css: Tabellenbereich ohne sichtbaren Fokus.' }
    }

    It 'verkleinert große Überschriften unter 390 px und verdeckt keinen Überlauf (WCAG 1.4.10)' {
        $css = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'assets/css/styles.css') -Encoding utf8
        if ($css -notmatch '@media \(max-width: 389\.98px\)\s*\{\s*h2,[^}]*font-size:\s*1\.85rem;[^}]*overflow-wrap:\s*anywhere') { throw 'styles.css ohne Umbruchregel für Überschriften unter 390 px.' }
        if ($css -notmatch '\.podcast-faq h2 \{[^}]*\}\s*\.ai-note h2 \{ font-size: 1\.4rem; \}') { throw 'styles.css: Überschrift im KI-Hinweis bricht unter 390 px mitten im Wort.' }
        if ($css -notmatch '(?m)^\.ai-note h2 \{ font-size: clamp\(1\.4rem, 7vw, 2rem\); \}') { throw 'styles.css: Überschrift im KI-Hinweis wächst nicht mit der Bildschirmbreite.' }
        if ($css -notmatch '(?m)^\.kasten li a \{[^}]*max-width:\s*100%;[^}]*min-height:\s*48px') { throw 'styles.css: Lange Links in den Kästen brechen nicht um oder die Tippfläche ist zu niedrig.' }
        $legal = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'assets/css/legal.css') -Encoding utf8
        if ($legal -notmatch '@media \(max-width: 389\.98px\)\s*\{\s*\.legal:not\(\.werkstatt, :has\(\.admin-form\)\) h1 \{ font-size: 2\.2rem; \}') { throw 'legal.css: Überschrift von Datenschutz und Impressum zu groß unter 390 px.' }
        foreach ($datei in @('styles.css', 'legal.css', 'buch.css')) {
            $inhalt = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "assets/css/$datei") -Encoding utf8
            if ($inhalt -match '(?m)(^|[\s,}])(html|body)\s*(,[^{}]*)?\{[^}]*overflow(-x)?:\s*(hidden|clip)') { throw "$datei verdeckt den Überlauf mit overflow auf html oder body." }
        }
    }

    It 'führt die Gestaltung der Seite in der Liste der FTP-Pfade' {
        $skript = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'scripts/publish-release.ps1') -Encoding utf8
        $liste = [regex]::Match($skript, '\$ftpPaths = @\(([^)]*)\)').Groups[1].Value
        foreach ($pfad in @('"werkstatt.html"', '"assets/css"')) {
            if (-not $liste.Contains($pfad)) { throw "FTP-Pfade ohne $pfad" }
        }
        $weitere = [regex]::Match($skript, '\$otherPublicPaths = @\(([^)]*)\)').Groups[1].Value
        if (-not $weitere) { throw 'Liste $otherPublicPaths nicht gefunden.' }
        if ($weitere.Contains('"assets/css"')) { throw 'assets/css steht doppelt: auch in $otherPublicPaths.' }
    }

    It 'steht in Paketliste, Sitemap und llms.txt' {
        . (Join-Path $script:RepoRoot 'scripts/gemeinsam.ps1')
        if ('werkstatt.html' -notin @(Get-PaketDateien -Projekt $script:RepoRoot)) { throw 'Paketliste ohne werkstatt.html.' }
        $sitemap = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'sitemap.xml') -Encoding utf8
        if ($sitemap -notmatch [regex]::Escape('<loc>https://berndmarnau.de/relingit/werkstatt.html</loc>')) { throw 'Sitemap ohne werkstatt.html.' }
        $llms = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'llms.txt') -Encoding utf8
        if ($llms -notmatch [regex]::Escape('(https://berndmarnau.de/relingit/werkstatt.html)')) { throw 'llms.txt ohne werkstatt.html.' }
    }
}
