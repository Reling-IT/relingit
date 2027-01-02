# Pester-Tests für das Ringbuch (ringbuch/index.html, docs/RINGBUCH.md): Inhalt
# gegen die Buchfassung, Generator, Einstieg auf der Startseite, Paketliste.
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Im Projekt nur lesend; Probedateien liegen unter TestDrive.

Describe 'Ringbuch für das Handy' {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        . (Join-Path $script:RepoRoot 'scripts/gemeinsam.ps1')
        $script:Generator = Join-Path $script:RepoRoot 'scripts/web/build_ringbuch.py'
        $script:Seite = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'ringbuch/index.html') -Encoding utf8
        $script:Buch = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'story/current/fahrt-zum-kunden.html') -Encoding utf8
        $script:Python = Get-Python3Aufruf

        function Invoke-Generator([string[]]$Argumente) {
            $vorher = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            try { $ausgabe = & $script:Python.Befehl @($script:Python.Vorab) -I $script:Generator @Argumente 2>&1 }
            finally { $ErrorActionPreference = $vorher }
            return [pscustomobject]@{ Exit = $LASTEXITCODE; Text = (($ausgabe | ForEach-Object { "$_" }) -join "`n") }
        }
        function New-Buchprobe([string]$Name, [string]$Inhalt) {
            $pfad = Join-Path $TestDrive $Name
            [System.IO.File]::WriteAllText($pfad, $Inhalt, [System.Text.UTF8Encoding]::new($false))
            return $pfad
        }
    }

    It 'passt zur Buchfassung in story/current' {
        $lauf = Invoke-Generator @('--pruefen')
        if ($lauf.Exit -ne 0) { throw "Exit $($lauf.Exit): $($lauf.Text)" }
    }

    It 'enthält jede Geschichte aus Teil 1 genau einmal' {
        $teil1 = $script:Buch.Substring(0, $script:Buch.IndexOf('class="part-divider"'))
        $soll = @([regex]::Matches($teil1, '<section class="scene">[\s\S]*?<h2 id="kap-([\w-]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
        $ist = @([regex]::Matches($script:Seite, '<article id="([\w-]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
        if ($soll.Count -lt 24 -or ($soll -join ',') -cne ($ist -join ',')) { throw "Soll: $($soll -join ',')`nIst:  $($ist -join ',')" }
    }

    It 'erkennt geänderten Text und eine Geschichte ohne Nummer' {
        $geaendert = New-Buchprobe 'geaendert.html' ($script:Buch -replace 'Kaffeeecke', 'Teeküche')
        $lauf = Invoke-Generator @('--pruefen', '--quelle', $geaendert)
        if ($lauf.Exit -eq 0) { throw 'Geänderter Text nicht erkannt.' }

        $ohneNummer = New-Buchprobe 'ohne-nummer.html' ($script:Buch.Replace('<h2 id="kap-umweg"', '<h2 id="kap-probe-neu"'))
        $lauf = Invoke-Generator @('--nur-quelle', '--quelle', $ohneNummer)
        if ($lauf.Exit -ne 2 -or $lauf.Text -notmatch 'ohne Nummer.*probe-neu') { throw "Exit $($lauf.Exit): $($lauf.Text)" }
    }

    It 'verweist am Ende einer Geschichte auf vorhandene Abschnitte' {
        $ziele = @([regex]::Matches($script:Seite, 'href="\.\./(geschichten/[\w-]+\.html)"') | ForEach-Object { $_.Groups[1].Value })
        if ($ziele.Count -lt 21 -or 'geschichten/datenstand.html' -notin $ziele -or 'geschichten/fehlerklassen.html' -notin $ziele) { throw "Verweise: $($ziele -join ', ')" }
        foreach ($ziel in $ziele) { if (-not (Test-Path -LiteralPath (Join-Path $script:RepoRoot $ziel))) { throw "Ziel fehlt: $ziel" } }
    }

    It 'führt Teil 2, Anhang und Systemlandschaft auf und öffnet sie im Fenster' {
        $rest = $script:Buch.Substring($script:Buch.IndexOf('class="part-divider"'))
        $soll = @([regex]::Matches($rest, '\bid="kap-([\w-]+)"') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -cne 'versionen' })
        $liste = [regex]::Match($script:Seite, '<div id="anhang">[\s\S]*?</div>').Value
        $ist = @([regex]::Matches($liste, '<a class="zeile" data-fenster href="\.\./geschichten/([\w-]+)\.html">') | ForEach-Object { $_.Groups[1].Value })
        if ($soll.Count -lt 15 -or ($soll -join ',') -cne ($ist -join ',')) { throw "Soll: $($soll -join ',')`nIst:  $($ist -join ',')" }

        $landschaft = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'systemlandschaft.html') -Encoding utf8
        $verweise = @([regex]::Matches($script:Seite, '<a [^>]*data-fenster href="\.\./systemlandschaft\.html(?:#([\w-]+))?"'))
        if ($verweise.Count -lt 2) { throw 'Verweis auf die Systemlandschaft fehlt im Menü oder in der Geschichte.' }
        foreach ($v in $verweise) {
            $anker = $v.Groups[1].Value
            if ($anker -and $landschaft -notmatch "id=`"$anker`"") { throw "systemlandschaft.html ohne Stelle #$anker" }
        }
        foreach ($ziel in @($ist | ForEach-Object { "geschichten/$_.html" }) + 'systemlandschaft.html') {
            if ((Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot $ziel) -Encoding utf8) -notmatch '<main\b') { throw "${ziel} ohne <main>: Das Fenster hielte die Seite für nicht geladen." }
        }
        $skript = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'ringbuch/ringbuch.js') -Encoding utf8
        foreach ($teil in @("history.pushState({ fenster: true }", "addEventListener('popstate'", 'if (!fenster.open) history.back()', 'w.location.replace(l.href)', "e.key === 'Escape'")) {
            if (-not $skript.Contains($teil)) { throw "ringbuch.js ohne ${teil}: Die Zurück-Taste oder Escape schließt das Fenster nicht." }
        }
        $regeln = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot '.htaccess') -Encoding utf8
        if ($regeln -notmatch "frame-src 'self'" -or $regeln -notmatch "frame-ancestors 'self'") { throw '.htaccess sperrt das Fenster des Ringbuchs.' }
    }

    It 'behält das Leerzeichen vor kursivem Text, wenn ein Absatz über den Seitenwechsel geht' {
        if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js wird für diesen Test benötigt.' }
        $ausgabe = & node (Join-Path $PSScriptRoot 'fixtures/ringbuch/seitenwechsel.js') (Join-Path $script:RepoRoot 'ringbuch/ringbuch.js') 'leerzeichen' 2>&1
        if ($LASTEXITCODE -ne 0) { throw (($ausgabe | ForEach-Object { "$_" }) -join "`n") }
    }

    It 'kommt ohne eingebettetes Skript, fremde Server und Cookies aus' {
        if ($script:Seite -match '<script(?![^>]*(src="ringbuch\.js"|type="application/json"))') { throw 'Eingebettetes Skript: die Content-Security-Policy sperrt es.' }
        if ($script:Seite -match '\son[a-z]+="') { throw 'Ereignis-Attribut im HTML.' }
        foreach ($datei in @('index.html', 'ringbuch.js', 'ringbuch.css', 'manifest.json')) {
            $inhalt = (Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot "ringbuch/$datei") -Encoding utf8).Replace('http://www.w3.org/', '')
            if ($inhalt -match '(src|href)="https?://|url\("?https?://|fetch\(|XMLHttpRequest|document\.cookie') { throw "${datei}: fremder Server, Abruf oder Cookie" }
        }
        if ($script:Seite -notmatch '<meta name="robots" content="noindex">') { throw 'noindex fehlt.' }
    }

    It 'nennt den Speicher im Browser in der Datenschutzerklärung' {
        $skript = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'ringbuch/ringbuch.js') -Encoding utf8
        $werte = @([regex]::Matches($skript, "merk\.set\('(\w+)'") | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
        if (($werte -join ',') -cne 'laut,schrift,stelle,ton') { throw "Gespeichert wird: $($werte -join ','). docs/RINGBUCH.md und datenschutz.html anpassen." }
        if ($skript -notmatch "if \(\$\('stelle'\)\.checked\) merkeStelle\(\);" -or $script:Seite -notmatch '<input type="checkbox" id="stelle">') { throw 'Lesestelle wird ohne eingeschalteten Schalter gespeichert.' }
        $datenschutz = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'datenschutz.html') -Encoding utf8
        if ($datenschutz -notmatch 'Ringbuch-Ansicht') { throw 'datenschutz.html nennt die Ringbuch-Ansicht nicht.' }
    }

    It 'hat eine Zeile im Kasten Lesen und steht vollständig in Paketliste und FTP-Pfaden' {
        $start = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'index.html') -Encoding utf8
        $kasten = [regex]::Match($start, '<section class="kasten" id="lesen"[\s\S]*?</section>').Value
        if (-not $kasten.Contains('href="ringbuch/index.html"')) { throw 'Kasten Lesen ohne Ringbuch.' }
        $paket = @(Get-PaketDateien -Projekt $script:RepoRoot)
        foreach ($datei in @('index.html', 'ringbuch.js', 'ringbuch.css', 'manifest.json', 'icon-192.png', 'icon-512.png')) {
            if ("ringbuch/$datei" -notin $paket) { throw "Paketliste ohne ringbuch/$datei" }
        }
        $skript = Get-Content -Raw -LiteralPath (Join-Path $script:RepoRoot 'scripts/publish-release.ps1') -Encoding utf8
        if (-not [regex]::Match($skript, '\$ftpPaths = @\(([^)]*)\)').Groups[1].Value.Contains('"ringbuch"')) { throw 'FTP-Pfade ohne ringbuch.' }
    }
}
