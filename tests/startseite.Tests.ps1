# Pester-Tests für Navigation und Kästen der Startseite (seit v1.45):
# vier Menüpunkte, vier gleichnamige Kästen, dasselbe Menü auf werkstatt.html
# und die Stellen, die app.js und die Prüfskripte in index.html erwarten.
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Nur lesend; es wird nichts geschrieben.

Describe 'Startseite: Navigation und Kästen (index.html)' {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        $script:Start = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'index.html') -Encoding utf8
        $script:Werkstatt = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'werkstatt.html') -Encoding utf8

        function Get-Menue {
            param([string]$Html)
            $nav = [regex]::Match($Html, '<nav aria-label="Hauptnavigation">[\s\S]*?</nav>').Value
            [regex]::Matches($nav, '<a href="(?<ziel>[^"]+)"[^>]*>(?<text>[^<]+)</a>') |
                ForEach-Object { "$($_.Groups['text'].Value)=$($_.Groups['ziel'].Value)" }
        }
    }

    It 'hat genau vier Menüpunkte' {
        $ist = (Get-Menue $script:Start) -join '|'
        if ($ist -cne 'Lesen=#lesen|Hören=#hoeren|Werkstatt=werkstatt.html|Mitmachen=#mitmachen') { throw "Menü: $ist" }
    }

    It 'zeigt auf werkstatt.html dasselbe Menü' {
        $ist = (Get-Menue $script:Werkstatt) -join '|'
        if ($ist -cne 'Lesen=index.html#lesen|Hören=index.html#hoeren|Werkstatt=werkstatt.html|Mitmachen=index.html#mitmachen') { throw "Menü: $ist" }
    }

    It 'hat vier Kästen mit Überschrift und mindestens einem Verweis' {
        $kaesten = [regex]::Matches($script:Start, '<section class="kasten" id="(?<id>[^"]+)"[\s\S]*?</section>')
        $namen = @($kaesten | ForEach-Object { $_.Groups['id'].Value }) -join '|'
        if ($namen -cne 'lesen|hoeren|einblick|mitmachen') { throw "Kästen: $namen" }
        foreach ($kasten in $kaesten) {
            if ($kasten.Value -notmatch "<h3 id=""$($kasten.Groups['id'].Value)-titel"">") { throw "Kasten ohne Überschrift: $($kasten.Groups['id'].Value)" }
            if ($kasten.Value -notmatch '<li><a href="[^"]+"') { throw "Kasten ohne Verweis: $($kasten.Groups['id'].Value)" }
        }
    }

    It 'hat für jede Sprungmarke der Seite genau ein Ziel' {
        foreach ($sprung in [regex]::Matches($script:Start, 'href="#(?<id>[^"]+)"')) {
            $id = $sprung.Groups['id'].Value
            $anzahl = [regex]::Matches($script:Start, "\sid=""$([regex]::Escape($id))""").Count
            if ($anzahl -ne 1) { throw "Sprungmarke #${id}: $anzahl Ziele" }
        }
    }

    It 'behält bisherige Sprungmarken und die Stellen für app.js' {
        foreach ($id in @('top', 'geschichte', 'trailer', 'podcast', 'handout', 'werkstatt', 'feedback', 'read-link', 'pdf-link', 'handout-download')) {
            if ($script:Start -notmatch "\sid=""$id""") { throw "id fehlt: $id" }
        }
        foreach ($merkmal in @('data-version', 'data-page-count', 'data-date')) {
            if ($script:Start -notmatch $merkmal) { throw "fehlt: $merkmal" }
        }
    }

    It 'bindet Gestaltung und Skript mit einer gemeinsamen Versionskennung ein' {
        # Ohne neue Kennung zeigt der Browser nach einem Upload neue Seiten mit gespeicherter alter Gestaltung.
        # impressum.html wurde für v1.45 nicht hochgeladen und bekommt die Kennung mit der nächsten Änderung.
        $kennungen = foreach ($seite in Get-ChildItem -LiteralPath $script:RepoRoot -Filter '*.html' -File | Where-Object Name -ne 'impressum.html') {
            $html = Get-Content -Raw -LiteralPath $seite.FullName -Encoding utf8
            foreach ($treffer in [regex]::Matches($html, '"assets/(?:css/(?:styles|legal)\.css|js/app\.js)(?:\?v=(?<v>[\w-]+))?"')) {
                if (-not $treffer.Groups['v'].Success) { throw "$($seite.Name) ohne Versionskennung: $($treffer.Value)" }
                $treffer.Groups['v'].Value
            }
        }
        $verschieden = @($kennungen | Sort-Object -Unique)
        if ($verschieden.Count -ne 1) { throw "Eine gemeinsame Kennung erwartet, gefunden: $($verschieden -join ', ')" }
    }

    It 'verlinkt die einfache Webseite des Buchs für Suchmaschinen' {
        if ($script:Start -notmatch 'href="buch\.html"') { throw 'Verweis auf buch.html fehlt.' }
    }

    It 'zeigt „Ihre Perspektive“ über dem Rückmeldeformular mit mindestens 4,5:1 Kontrast' {
        $css = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'assets/css/styles.css') -Encoding utf8
        function Get-Farbe([string]$Auswahl, [string]$Eigenschaft) {
            $treffer = [regex]::Match($css, "(?m)^$([regex]::Escape($Auswahl)) \{[^}]*?(?<![-\w])${Eigenschaft}: var\((?<name>--[\w-]+)\)")
            if (-not $treffer.Success) { throw "$Auswahl ohne $Eigenschaft als Farbvariable" }
            [regex]::Match($css, "(?m)^\s*$($treffer.Groups['name'].Value): (?<hex>#[0-9a-fA-F]{6});").Groups['hex'].Value
        }
        function Get-Leuchtdichte([string]$Hex) {
            $anteile = foreach ($i in 1, 3, 5) {
                $c = [Convert]::ToInt32($Hex.Substring($i, 2), 16) / 255
                if ($c -le 0.04045) { $c / 12.92 } else { [Math]::Pow(($c + 0.055) / 1.055, 2.4) }
            }
            0.2126 * $anteile[0] + 0.7152 * $anteile[1] + 0.0722 * $anteile[2]
        }
        if ($script:Start -notmatch '<section class="feedback"[\s\S]*?<p class="section-label">Ihre Perspektive</p>') { throw 'Zeile „Ihre Perspektive“ fehlt.' }
        $schrift = Get-Leuchtdichte (Get-Farbe '.feedback .section-label' 'color')
        $grund = Get-Leuchtdichte (Get-Farbe '.feedback' 'background')
        $kontrast = ([Math]::Max($schrift, $grund) + 0.05) / ([Math]::Min($schrift, $grund) + 0.05)
        if ($kontrast -lt 4.5) { throw "Kontrast $([Math]::Round($kontrast, 2)):1" }
    }
}
