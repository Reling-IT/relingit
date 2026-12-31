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

    It 'verlinkt die einfache Webseite des Buchs für Suchmaschinen' {
        if ($script:Start -notmatch 'href="buch\.html"') { throw 'Verweis auf buch.html fehlt.' }
    }
}
