# Pester-Tests zur Barrierefreiheit der Website:
# Hauptüberschrift der Ansichtsseiten, Abstand unter der Hinweiskarte,
# Sprachauszeichnung des Podcast-Werkzeugs und Zahl der Standards in anhang.html.
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Nur lesend; es wird nichts geschrieben.

Describe 'Barrierefreiheit der Website' {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        function Get-Seite([string]$Datei) {
            Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot $Datei) -Encoding utf8
        }
    }

    It 'hat auf jeder Ansichtsseite genau eine Hauptüberschrift' {
        foreach ($datei in @('anhang.html', 'pdf.html', 'handout.html', 'handout-pdf.html')) {
            $treffer = [regex]::Matches((Get-Seite $datei), '<h1\b[^>]*>(?<text>[^<]+)</h1>')
            if ($treffer.Count -ne 1) { throw "${datei}: $($treffer.Count) Hauptüberschriften" }
            if (-not $treffer[0].Groups['text'].Value.Trim()) { throw "${datei}: Hauptüberschrift ist leer" }
        }
    }

    It 'versteckt Überschriften nur vor dem Auge, nicht vor Vorleseprogrammen' {
        $regel = [regex]::Match((Get-Seite 'assets/css/styles.css'), '(?m)^\.nur-vorlesen \{[^}]*\}').Value
        if (-not $regel) { throw 'styles.css ohne Regel .nur-vorlesen' }
        if ($regel -notmatch 'clip-path:\s*inset\(50%\)') { throw '.nur-vorlesen ist sichtbar.' }
        if ($regel -match 'display:\s*none|visibility:\s*hidden') { throw '.nur-vorlesen ist auch für Vorleseprogramme verborgen.' }
    }

    It 'hält per Tastatur erreichte Elemente über der Hinweiskarte, nur solange sie sichtbar ist' {
        if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js wird für diesen Test benötigt.' }
        $pruefer = Join-Path $script:RepoRoot 'tests/fixtures/startseite/hinweiskarte.js'
        $app = Join-Path $script:RepoRoot 'assets/js/app.js'
        $vorher = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try { $ausgabe = & node $pruefer $app 2>&1 } finally { $ErrorActionPreference = $vorher }
        if ($LASTEXITCODE -ne 0) { throw (($ausgabe | ForEach-Object { "$_" }) -join "`n") }
    }

    It 'zeichnet „Google Gemini Notebook“ überall als englisch aus, den Zusatz „früher“ nicht' {
        $name = 'Google Gemini Notebook'
        $auszeichnung = "<span lang=""en"">$name</span>"
        foreach ($datei in @('index.html', 'ueber.html', 'werkstatt.html', 'datenschutz.html')) {
            $seite = Get-Seite $datei
            if (-not $seite.Contains($name)) { throw "${datei}: Name nicht gefunden" }
            if ($seite.Replace($auszeichnung, '').Contains($name)) { throw "${datei}: Name ohne lang=""en""" }
            if ($seite -notmatch [regex]::Escape("$auszeichnung (früher NotebookLM)")) { throw "${datei}: Zusatz fehlt oder ist mit ausgezeichnet" }
        }
    }

    It 'nennt in der Beschreibung von anhang.html so viele Standards wie das Buch' {
        $buch = Get-Seite 'story/current/fahrt-zum-kunden.html'
        $kasten = [regex]::Match($buch, '<section class="appendix" id="kap-sieben-standards">[\s\S]*?</section>').Value
        $zahl = [regex]::Match($kasten, '<h2>Die (?<zahl>\w+) Standards').Groups['zahl'].Value
        if (-not $zahl) { throw 'Überschrift der Standards im Buch nicht gefunden' }
        $beschreibung = [regex]::Match((Get-Seite 'anhang.html'), '<meta name="description" content="(?<text>[^"]+)">').Groups['text'].Value
        if (-not $beschreibung.Contains("Die $zahl Standards")) { throw "Buch: $zahl Standards; anhang.html: $beschreibung" }
    }
}
