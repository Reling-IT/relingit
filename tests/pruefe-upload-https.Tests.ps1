# Pester-Tests für scripts/pruefe-upload-https.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Ohne Internet: Ein kleiner Webserver auf 127.0.0.1 liefert die Dateien aus dem
# Speicher und schreibt jeden Abruf mit. Paket und Git-Stand entstehen im TestDrive.
# Das Skript läuft unverändert aus scripts/ in einem eigenen pwsh-Prozess.

Describe "pruefe-upload-https.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        Add-Type -AssemblyName System.IO.Compression
        $script:Skript = Join-Path $script:RepoRoot "scripts/pruefe-upload-https.ps1"

        function ConvertTo-Bytes([string]$Text) { return , (New-Object System.Text.UTF8Encoding($false)).GetBytes($Text) }

        # Webserver: Live.Dateien Pfad -> Bytes, Live.Koepfe Pfad -> Kopfzeilen;
        # .htaccess 403, Live.Umleitung Pfad -> Ziel (302), alles andere 404. Die Abrufe
        # PruefseiteAb bis PruefseiteBis (ab 1 gezählt) bekommen die Prüfseite des Hosters.
        $script:Live = [hashtable]::Synchronized(@{ Dateien = @{}; Koepfe = @{}; Umleitung = @{}; PruefseiteAb = 0; PruefseiteBis = 0; Abrufe = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList)) })
        $probe = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
        $probe.Start(); $port = $probe.LocalEndpoint.Port; $probe.Stop()
        $script:Basis = "http://127.0.0.1:$port/relingit"
        $script:Server = New-Object System.Net.HttpListener
        $script:Server.Prefixes.Add("http://127.0.0.1:$port/")
        $script:Server.Start()
        $script:Laeufer = [powershell]::Create()
        $null = $script:Laeufer.AddScript({
            param($Server, $Live)
            while ($Server.IsListening) {
                try { $kontext = $Server.GetContext() } catch { break }
                $antwort = $kontext.Response
                try {
                    $pfad = [uri]::UnescapeDataString($kontext.Request.Url.AbsolutePath) -replace '^/relingit/', ''
                    $null = $Live.Abrufe.Add("$($kontext.Request.HttpMethod) $pfad")
                    $nr = $Live.Abrufe.Count
                    if ($Live.PruefseiteAb -gt 0 -and $nr -ge $Live.PruefseiteAb -and $nr -le $Live.PruefseiteBis) {
                        # Status 200 mit genau den Kopfzeilen, auf die -Wirkung achtet.
                        $antwort.AddHeader("X-Robots-Tag", "noindex")
                        $antwort.ContentType = "text/html; charset=utf-8"
                        [byte[]]$bytes = [System.Text.Encoding]::UTF8.GetBytes("<html><head><title>One moment, please...</title></head></html>")
                        $antwort.ContentLength64 = $bytes.Length
                        $antwort.OutputStream.Write($bytes, 0, $bytes.Length)
                    }
                    elseif ($Live.Umleitung.ContainsKey($pfad)) { $antwort.Redirect("/relingit/$($Live.Umleitung[$pfad])") }
                    elseif ($pfad -eq '.htaccess') { $antwort.StatusCode = 403 }
                    elseif (-not $Live.Dateien.ContainsKey($pfad)) { $antwort.StatusCode = 404 }
                    else {
                        if ($Live.Koepfe.ContainsKey($pfad)) { foreach ($k in $Live.Koepfe[$pfad].Keys) { $antwort.AddHeader($k, $Live.Koepfe[$pfad][$k]) } }
                        [byte[]]$bytes = $Live.Dateien[$pfad]
                        $antwort.ContentLength64 = $bytes.Length
                        $antwort.OutputStream.Write($bytes, 0, $bytes.Length)
                    }
                } catch { } finally { $antwort.Close() }
            }
        }).AddArgument($script:Server).AddArgument($script:Live)
        $null = $script:Laeufer.BeginInvoke()

        # Vergleichsstand v1.00 in einem kleinen Git-Repository (Blobs mit LF).
        $script:Projekt = Join-Path $TestDrive "projekt"
        New-Item -ItemType Directory -Path $script:Projekt -Force | Out-Null
        Write-Utf8Datei (Join-Path $script:Projekt ".gitignore") "*.mp3`n"
        Write-Utf8Datei (Join-Path $script:Projekt ".htaccess") "Options -Indexes`n"
        Write-Utf8Datei (Join-Path $script:Projekt "übersicht.html") "<p>Umlaut im Namen</p>`n"
        Write-Utf8Datei (Join-Path $script:Projekt "index.html") "<p>alt</p>`n"
        Write-Utf8Datei (Join-Path $script:Projekt "gleich.html") "<p>bleibt ä</p>`nZeile 2`n"
        Write-Utf8Datei (Join-Path $script:Projekt "assets/js/app.js") "const fallbackRelease = {`n  version: `"1.00`",`n  date: `"5. September 2026`",`n  pageCount: 64,`n};`n"
        [System.IO.File]::WriteAllBytes((Join-Path $script:Projekt "logo.png"), [byte[]](137, 80, 13, 10, 0, 255))
        $script:Git = @("-C", $script:Projekt, "-c", "user.name=Test", "-c", "user.email=test@example.invalid", "-c", "core.autocrlf=false", "-c", "commit.gpgsign=false", "-c", "tag.gpgsign=false")
        foreach ($befehl in @(@("init", "-q"), @("add", "-A"), @("commit", "-q", "-m", "Stand"), @("tag", "v1.00"))) {
            & git @script:Git @befehl 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "git $($befehl -join ' ') fehlgeschlagen" }
        }

        # Inhalt des Pakets: Text mit CRLF wie aus einem Windows-Arbeitsbaum.
        # Gegenüber v1.00: index.html und app.js geändert, neu/bild.png neu, folge.mp3 nicht in Git.
        function New-Inhalt {
            return [ordered]@{
                ".htaccess"        = ConvertTo-Bytes "Options -Indexes`r`n# neu`r`n"
                "index.html"       = ConvertTo-Bytes "<p>neu ö</p>`r`nZeile 2`r`n"
                "gleich.html"      = ConvertTo-Bytes "<p>bleibt ä</p>`r`nZeile 2`r`n"
                "assets/js/app.js" = ConvertTo-Bytes "const fallbackRelease = {`r`n  version: `"1.01`",`r`n  date: `"7. November 2026`",`r`n  pageCount: 80,`r`n};`r`n"
                "logo.png"         = [byte[]](137, 80, 13, 10, 0, 255)
                "neu/bild.png"     = [byte[]](137, 80, 13, 10, 1, 254)
                "folge.mp3"        = [byte[]](73, 68, 51, 0)
            }
        }
        function New-Paket([System.Collections.Specialized.OrderedDictionary]$Inhalt) {
            $pfad = Join-Path $TestDrive "paket-$([guid]::NewGuid().ToString('N')).zip"
            $strom = [System.IO.File]::Open($pfad, [System.IO.FileMode]::CreateNew)
            $archiv = New-Object System.IO.Compression.ZipArchive($strom, [System.IO.Compression.ZipArchiveMode]::Create)
            try {
                foreach ($name in @($Inhalt.Keys) + "UPLOAD-MANIFEST.txt") {
                    [byte[]]$bytes = if ($Inhalt.Contains($name)) { $Inhalt[$name] } else { ConvertTo-Bytes "Manifest" }
                    $ziel = $archiv.CreateEntry($name).Open()
                    try { $ziel.Write($bytes, 0, $bytes.Length) } finally { $ziel.Dispose() }
                }
            } finally { $archiv.Dispose(); $strom.Dispose() }
            return $pfad
        }
        # Webspace nach vollständigem Upload; Abrufe zurücksetzen.
        function Set-Live([System.Collections.Specialized.OrderedDictionary]$Inhalt) {
            $dateien = @{}
            foreach ($name in $Inhalt.Keys) { $dateien[$name] = $Inhalt[$name] }
            $script:Live.Dateien = $dateien
            $script:Live.Koepfe = @{}
            $script:Live.Umleitung = @{}
            $script:Live.PruefseiteAb = 0
            $script:Live.PruefseiteBis = 0
            $script:Live.Abrufe.Clear()
        }
        # Seiten und Kopfzeilen, die -Wirkung erwartet.
        function Add-Wirkung {
            foreach ($name in @("", "llms.txt", "sitemap.xml", "story/current/fahrt-zum-kunden.html")) { $script:Live.Dateien[$name] = ConvertTo-Bytes "x" }
            $script:Live.Koepfe = @{
                "llms.txt"    = @{ "Content-Type" = "text/plain; charset=UTF-8" }
                "sitemap.xml" = @{ "Content-Type" = "application/xml; charset=utf-8" }
                "story/current/fahrt-zum-kunden.html" = @{ "X-Robots-Tag" = "noindex" }
            }
        }

        # Start mit -File, damit Exit-Code 2 unverändert ankommt (-Command liefert nur 0/1).
        function Invoke-Pruefung([string]$Zip, [string[]]$Argumente = @("-Vergleichsstand", "v1.00")) {
            $vorher = $ErrorActionPreference
            $vorherEncoding = [Console]::OutputEncoding
            $ErrorActionPreference = "Continue"
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            try {
                $ausgabe = & (Get-PwshPfad) -NoProfile -NonInteractive -File $script:Skript -Zip $Zip -BasisUrl $script:Basis -Projekt $script:Projekt -PauseMs 0 -TimeoutSek 20 @Argumente 2>&1 | ForEach-Object { "$_" }
                $exitCode = $LASTEXITCODE
            } finally {
                $ErrorActionPreference = $vorher
                [Console]::OutputEncoding = $vorherEncoding
            }
            $text = $ausgabe -join "`n"
            $zeilen = @{}
            foreach ($t in [regex]::Matches($text, '(?m)^\| \d+ \| `(?<datei>[^`]+)` \|[^|]*\|[^|]*\|[^|]*\| (?<ergebnis>[^|]+) \|')) { $zeilen[$t.Groups['datei'].Value] = $t.Groups['ergebnis'].Value }
            return [pscustomobject]@{ ExitCode = $exitCode; Ausgabe = $text; Zeilen = $zeilen }
        }
        function Assert-Lauf($Ergebnis, [int]$ExitCode, [string]$Erwartet) {
            if ($Ergebnis.ExitCode -ne $ExitCode) { throw "Erwartet Exit $ExitCode, erhalten $($Ergebnis.ExitCode).`n$($Ergebnis.Ausgabe)" }
            $ist = (@($Ergebnis.Zeilen.Keys | Sort-Object | ForEach-Object { "$_=$($Ergebnis.Zeilen[$_])" })) -join ";"
            if ($ist -ne $Erwartet) { throw "Erwartet '$Erwartet', erhalten '$ist'.`n$($Ergebnis.Ausgabe)" }
        }
        function Assert-Abbruch($Ergebnis, [string]$Muster) {
            if ($Ergebnis.ExitCode -ne 2) { throw "Erwartet Exit 2, erhalten $($Ergebnis.ExitCode).`n$($Ergebnis.Ausgabe)" }
            Assert-Enthaelt $Ergebnis $Muster
            if ($script:Live.Abrufe.Count -ne 0) { throw "Abbruch erst nach Abrufen: $($script:Live.Abrufe -join ', ')" }
        }
    }

    AfterAll {
        if ($script:Server) { $script:Server.Close() }
        if ($script:Laeufer) { $script:Laeufer.Dispose() }
    }

    It "alles gleich: leitet die Dateien aus Paket und Tag ab, CRLF im Paket gegen LF live, Exit 0" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $script:Live.Dateien["index.html"] = ConvertTo-Bytes "<p>neu ö</p>`nZeile 2`n"
        $e = Invoke-Pruefung (New-Paket $inhalt)
        Assert-Lauf $e 0 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH"
        Assert-Enthaelt $e 'gegenüber v1\.00: 1 neu, 2 geändert, 1 nicht in Git geführt'
        Assert-Enthaelt $e '4 Dateien; 2 weitere im Paket nicht geprüft'
        Assert-Enthaelt $e 'Ergebnis: OK, 4 von 4 gleich'
        # Nur GET, jede Datei einmal; Manifest, .htaccess und Unverändertes nie.
        $abrufe = @($script:Live.Abrufe | Sort-Object) -join ";"
        if ($abrufe -ne "GET assets/js/app.js;GET folge.mp3;GET index.html;GET neu/bild.png") { throw "Abrufe: $abrufe" }
        # Die Ausgabe geht in öffentliche Berichte: keine lokalen Pfade.
        if ($e.Ausgabe.Contains((Split-Path -Parent $script:Projekt))) { throw "Lokaler Pfad in der Ausgabe:`n$($e.Ausgabe)" }
    }

    It "eine Datei geändert: genau eine Abweichung, Exit 1" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $script:Live.Dateien["index.html"] = ConvertTo-Bytes "<p>alt</p>`n"
        $e = Invoke-Pruefung (New-Paket $inhalt)
        Assert-Lauf $e 1 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;index.html=ABWEICHUNG;neu/bild.png=GLEICH"
        Assert-Enthaelt $e 'gleich 3, gleich ohne Rückfallwerte 0, Abweichung 1, nicht abrufbar 0'
    }

    It "eine Datei fehlt: nicht abrufbar (404), Exit 1" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $script:Live.Dateien.Remove("neu/bild.png")
        $e = Invoke-Pruefung (New-Paket $inhalt)
        Assert-Lauf $e 1 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=NICHT ABRUFBAR"
        Assert-Enthaelt $e '\| 404 \| NICHT ABRUFBAR'
    }

    It "behandelt CRLF und LF nur bei Textdateien gleich, leere Live-Datei ist eine Abweichung" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $script:Live.Dateien["neu/bild.png"] = [byte[]](137, 80, 10, 1, 254)
        $script:Live.Dateien["index.html"] = [byte[]]@()
        $e = Invoke-Pruefung (New-Paket $inhalt)
        Assert-Lauf $e 1 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;index.html=ABWEICHUNG;neu/bild.png=ABWEICHUNG"
    }

    It "gleich ohne Rückfallwerte: zählt als gleich und wird ausgewiesen; eine echte Änderung daneben nicht" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $alt = [System.IO.File]::ReadAllText((Join-Path $script:Projekt "assets/js/app.js"))
        $script:Live.Dateien["assets/js/app.js"] = ConvertTo-Bytes $alt
        $zip = New-Paket $inhalt
        $e = Invoke-Pruefung $zip
        Assert-Lauf $e 0 "assets/js/app.js=GLEICH OHNE RÜCKFALLWERTE;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH"
        Assert-Enthaelt $e 'gleich 3, gleich ohne Rückfallwerte 1, Abweichung 0'
        Assert-Enthaelt $e 'Ergebnis: OK, 4 von 4 gleich'

        $script:Live.Dateien["assets/js/app.js"] = ConvertTo-Bytes ($alt + "alteFunktion();`n")
        $e = Invoke-Pruefung $zip
        Assert-Lauf $e 1 "assets/js/app.js=ABWEICHUNG;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH"
    }

    It "falsche Prüfsumme des ZIP: Abbruch ohne Abruf, Exit 2; richtige auch klein geschrieben gültig" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $zip = New-Paket $inhalt
        Assert-Abbruch (Invoke-Pruefung $zip @("-Alle", "-ErwartetHash", ("0" * 64))) 'SHA-256 des ZIP ist [0-9A-F]{64}, erwartet 0{64}'
        $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
        $e = Invoke-Pruefung $zip @("-Alle", "-ErwartetHash", $hash)
        Assert-Lauf $e 0 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;gleich.html=GLEICH;index.html=GLEICH;logo.png=GLEICH;neu/bild.png=GLEICH"
    }

    It "prüft mit -Liste nur die genannten Dateien" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $liste = Join-Path $TestDrive "liste.txt"
        Write-Utf8Datei $liste "# Kommentar`r`n`r`n.htaccess`r`nlogo.png`r`ngleich.html`r`n"
        $zip = New-Paket $inhalt
        Assert-Lauf (Invoke-Pruefung $zip @("-Liste", $liste)) 0 "gleich.html=GLEICH;logo.png=GLEICH"
        $script:Live.Abrufe.Clear()
        Write-Utf8Datei $liste "gibt-es-nicht.html`n"
        Assert-Abbruch (Invoke-Pruefung $zip @("-Liste", $liste)) 'nicht im ZIP: gibt-es-nicht\.html'
    }

    It "bricht ohne brauchbare Auswahl mit Exit 2 ab, statt nichts zu prüfen" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $zip = New-Paket $inhalt
        Assert-Abbruch (Invoke-Pruefung $zip @()) 'Genau eine Angabe'
        Assert-Abbruch (Invoke-Pruefung $zip @("-Alle", "-Vergleichsstand", "v1.00")) 'Genau eine Angabe'
        Assert-Abbruch (Invoke-Pruefung $zip @("-Vergleichsstand", "v9.99")) 'Vergleichsstand in Git nicht gefunden: v9\.99'
        Assert-Abbruch (Invoke-Pruefung (Join-Path $TestDrive "fehlt.zip")) 'ZIP fehlt'
        $kaputt = Join-Path $TestDrive "kaputt.zip"
        Write-Utf8Datei $kaputt "kein ZIP"
        Assert-Abbruch (Invoke-Pruefung $kaputt) 'ZIP nicht lesbar'
        $unveraendert = [ordered]@{ "gleich.html" = $inhalt["gleich.html"]; "logo.png" = $inhalt["logo.png"] }
        Assert-Abbruch (Invoke-Pruefung (New-Paket $unveraendert)) 'Keine Datei zu prüfen'
    }

    It "prüft mit -Wirkung die Kopfzeilen; fehlende Wirkung ergibt Exit 1" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $zip = New-Paket $inhalt
        Add-Wirkung
        $e = Invoke-Pruefung $zip @("-Vergleichsstand", "v1.00", "-Wirkung")
        if ($e.ExitCode -ne 0) { throw "Erwartet Exit 0, erhalten $($e.ExitCode).`n$($e.Ausgabe)" }
        Assert-Enthaelt $e 'Wirkung der \.htaccess: OK'
        Assert-Enthaelt $e 'gesperrt \| HTTP 403 \| HTTP 403 \| OK'

        $script:Live.Koepfe.Remove("story/current/fahrt-zum-kunden.html")
        $e = Invoke-Pruefung $zip @("-Vergleichsstand", "v1.00", "-Wirkung")
        if ($e.ExitCode -ne 1) { throw "Erwartet Exit 1, erhalten $($e.ExitCode).`n$($e.Ausgabe)" }
        Assert-Enthaelt $e 'Wirkung der \.htaccess: 1 Abweichung'

        Add-Wirkung
        $script:Live.Dateien.Remove("")
        $e = Invoke-Pruefung $zip @("-Vergleichsstand", "v1.00", "-Wirkung")
        if ($e.ExitCode -ne 1) { throw "Startseite fehlt: erwartet Exit 1, erhalten $($e.ExitCode).`n$($e.Ausgabe)" }
        Assert-Enthaelt $e 'Startseite \| HTTP 200 \| HTTP 404 \| ABWEICHUNG'
        Assert-Enthaelt $e 'Wirkung der \.htaccess: 1 Abweichung'
    }

    It "Prüfseite des Hosters: einmal wiederholen, danach weiter, Exit 0" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $script:Live.PruefseiteAb = 2; $script:Live.PruefseiteBis = 2
        $e = Invoke-Pruefung (New-Paket $inhalt) @("-Vergleichsstand", "v1.00", "-PruefseitePauseMs", "0")
        Assert-Lauf $e 0 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH"
        if ($script:Live.Abrufe.Count -ne 5) { throw "Abrufe: $($script:Live.Abrufe -join ', ')" }
    }

    It "Prüfseite des Hosters bleibt: nicht abrufbar statt Abweichung, keine weiteren Abrufe, Exit 1" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        Add-Wirkung
        $script:Live.PruefseiteAb = 2; $script:Live.PruefseiteBis = 99
        $e = Invoke-Pruefung (New-Paket $inhalt) @("-Vergleichsstand", "v1.00", "-Wirkung", "-PruefseitePauseMs", "0")
        $gesperrt = "NICHT ABRUFBAR (Prüfseite)"
        Assert-Lauf $e 1 "assets/js/app.js=$gesperrt;folge.mp3=$gesperrt;index.html=GLEICH;neu/bild.png=$gesperrt"
        if ($script:Live.Abrufe.Count -ne 3) { throw "Abrufe: $($script:Live.Abrufe -join ', ')" }
        Assert-Enthaelt $e 'Wirkung der \.htaccess: 5 Abweichung'
        Assert-Enthaelt $e 'keine Aussage über den Inhalt'
    }

    It "Prüfseite bei den Wirkungspunkten zählt nie als erfüllt, auch nicht mit noindex und charset" {
        $inhalt = New-Inhalt
        $zip = New-Paket $inhalt
        # Vier Dateien, dann llms.txt (5), sitemap.xml (6), fahrt-zum-kunden.html (7), Startseite (8), .htaccess (9).
        foreach ($fall in @(@(5, 5), @(7, 3), @(8, 2), @(9, 1))) {
            Set-Live $inhalt
            Add-Wirkung
            $script:Live.PruefseiteAb = $fall[0]; $script:Live.PruefseiteBis = 99
            $e = Invoke-Pruefung $zip @("-Vergleichsstand", "v1.00", "-Wirkung", "-PruefseitePauseMs", "0")
            if ($e.ExitCode -ne 1) { throw "Prüfseite ab Abruf $($fall[0]): erwartet Exit 1, erhalten $($e.ExitCode).`n$($e.Ausgabe)" }
            Assert-Enthaelt $e "Wirkung der \.htaccess: $($fall[1]) Abweichung"
            $punkte = [regex]::Matches($e.Ausgabe, '\| NICHT ABRUFBAR \(Prüfseite\) \|').Count
            if ($punkte -ne $fall[1]) { throw "Prüfseite ab Abruf $($fall[0]): $punkte Punkte statt $($fall[1]).`n$($e.Ausgabe)" }
            if ($script:Live.Abrufe.Count -ne $fall[0] + 1) { throw "Abrufe: $($script:Live.Abrufe -join ', ')" }
        }
    }

    It "neuer statt alter Tag: nur nicht in Git geführte Dateien übrig, Exit 2 ohne Abruf" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $zip = New-Paket $inhalt
        # v1.01 entspricht dem Paket, nur die MP3 fehlt dort wie im echten Repository.
        foreach ($name in $inhalt.Keys) {
            $ziel = Join-Path $script:Projekt $name
            New-Item -ItemType Directory -Path (Split-Path -Parent $ziel) -Force | Out-Null
            [System.IO.File]::WriteAllBytes($ziel, $inhalt[$name])
        }
        foreach ($befehl in @(@("-c", "core.autocrlf=input", "add", "-A"), @("commit", "-q", "-m", "Neu"), @("tag", "v1.01"), @("reset", "-q", "--hard", "v1.00"))) {
            & git @script:Git @befehl 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "git $($befehl -join ' ') fehlgeschlagen" }
        }
        Assert-Abbruch (Invoke-Pruefung $zip @("-Vergleichsstand", "v1.01")) 'Falscher Vergleichsstand\?.*-Liste'
        # Ein reiner Audio-Upload geht über die feste Liste.
        $liste = Join-Path $TestDrive "audio.txt"
        Write-Utf8Datei $liste "folge.mp3`n"
        Assert-Lauf (Invoke-Pruefung $zip @("-Liste", $liste)) 0 "folge.mp3=GLEICH"
    }

    It "nennt in der Schlusszeile Dateien, die nur ohne Rückfallwerte gleich sind; story/current ist ausgenommen" {
        $inhalt = New-Inhalt
        $inhalt["story/current/fahrt-zum-kunden.html"] = ConvertTo-Bytes "<script>version: `"1.01`"</script>`r`n"
        Set-Live $inhalt
        $script:Live.Dateien["assets/js/app.js"] = ConvertTo-Bytes ([System.IO.File]::ReadAllText((Join-Path $script:Projekt "assets/js/app.js")))
        $zip = New-Paket $inhalt
        $e = Invoke-Pruefung $zip
        Assert-Lauf $e 0 "assets/js/app.js=GLEICH OHNE RÜCKFALLWERTE;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH;story/current/fahrt-zum-kunden.html=GLEICH"
        Assert-Enthaelt $e '(?m)^- Ergebnis: OK, 5 von 5 gleich, davon 1 nur ohne Rückfallwerte gleich: `assets/js/app\.js`, Upload dieser Dateien prüfen$'

        $script:Live.Dateien["story/current/fahrt-zum-kunden.html"] = ConvertTo-Bytes "<script>version: `"1.00`"</script>`n"
        $e = Invoke-Pruefung $zip
        Assert-Lauf $e 1 "assets/js/app.js=GLEICH OHNE RÜCKFALLWERTE;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH;story/current/fahrt-zum-kunden.html=ABWEICHUNG"
    }

    It "erkennt unveränderte Dateien mit Umlaut im Namen und zeigt Umleitungen an" {
        $inhalt = New-Inhalt
        $inhalt["übersicht.html"] = ConvertTo-Bytes "<p>Umlaut im Namen</p>`r`n"
        Set-Live $inhalt
        $script:Live.Umleitung["index.html"] = "anders.html"
        $script:Live.Dateien["anders.html"] = $inhalt["index.html"]
        $e = Invoke-Pruefung (New-Paket $inhalt)
        Assert-Lauf $e 0 "assets/js/app.js=GLEICH;folge.mp3=GLEICH;index.html=GLEICH;neu/bild.png=GLEICH"
        Assert-Enthaelt $e '\| 200, umgeleitet nach http://127\.0\.0\.1:\d+/relingit/anders\.html \| GLEICH'
    }

    It "ungültige Parameter: Exit 2 statt einer Abweichung" {
        $inhalt = New-Inhalt
        Set-Live $inhalt
        $zip = New-Paket $inhalt
        Assert-Abbruch (Invoke-Pruefung $zip @("-Alle", "-Vergleichstand", "v1.00")) 'Unbekannte Angabe: -Vergleichstand v1\.00'
        Assert-Abbruch (Invoke-Pruefung "" @("-Alle")) 'ZIP fehlt'
        Assert-Abbruch (Invoke-Pruefung $zip @("-Alle", "-PruefseitePauseMs", "-5")) 'Pausen'
    }

    It "ruft in der Voreinstellung nicht schneller ab als live-pruefen.ps1" {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($script:Skript, [ref]$null, [ref]$null)
        $pause = ($ast.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq "PauseMs" }).DefaultValue.Value
        $live = [regex]::Match([System.IO.File]::ReadAllText((Join-Path $script:RepoRoot "scripts/live-pruefen.ps1")), '\$script:AbrufPauseMs = (\d+)').Groups[1].Value
        if ("$pause" -ne $live) { throw "Pause $pause ms, live-pruefen.ps1 $live ms" }
    }

    It "hat die Vergleichsregeln nur einmal, in gemeinsam.ps1" {
        foreach ($name in @("ConvertTo-LfBytes", "ConvertTo-ReleaseNeutralBytes", "Get-BytesHash", "Test-HosterPruefseiteBytes")) {
            $orte = @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot "scripts") -Filter "*.ps1" -File |
                Where-Object { [System.IO.File]::ReadAllText($_.FullName) -match "(?m)^\s*function\s+$name\b" } | ForEach-Object Name)
            if (($orte -join ",") -ne "gemeinsam.ps1") { throw "$name steht in: $($orte -join ', ')" }
        }
    }
}
