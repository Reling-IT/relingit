# Pester-Tests für scripts/vorschau.ps1 -WlanAdresse und scripts/vorschau-server.py (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Nur 127.0.0.1, freie Ports, kein Internet. Die Anfragen gehen roh über TCP, weil
# Invoke-WebRequest Pfade mit ".." schon vor dem Senden auflöst.

Describe "vorschau.ps1 -WlanAdresse und vorschau-server.py" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        . (Join-Path $script:RepoRoot "scripts/gemeinsam.ps1")
        $script:Python = Get-Python3Aufruf
        if (-not $script:Python) { throw "Python 3 wird für scripts/vorschau-server.py benötigt." }
        $script:ServerSkript = Join-Path $script:RepoRoot "scripts/vorschau-server.py"
        $script:LeereKonfiguration = "// Lokale Vorschau (scripts/vorschau.ps1): ohne Supabase, Seiten zeigen die lokale Rückfallfassung.`nwindow.SUPABASE_CONFIG = Object.freeze({ url: `"`", publishableKey: `"`" });`n"

        function Get-FreierPort {
            $probe = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
            $probe.Start(); $port = $probe.LocalEndpoint.Port; $probe.Stop()
            return $port
        }

        # Kleiner Ordner zum Ausliefern; daneben liegt eine Datei, die nie erreichbar sein darf.
        function New-Ordner([string]$Name) {
            $ordner = Join-Path $TestDrive "$Name/site"
            Write-Utf8Datei (Join-Path $ordner "index.html") "STARTSEITE"
            Write-Utf8Datei (Join-Path $ordner "ton.mp3") "0123456789"
            Write-Utf8Datei (Join-Path $ordner "ringbuch/index.html") "RINGBUCH"
            Write-Utf8Datei (Join-Path $ordner "assets/js/supabase-config.js") $script:LeereKonfiguration
            Write-Utf8Datei (Join-Path $ordner ".git/config") "GEHEIM"
            Write-Utf8Datei (Join-Path $TestDrive "$Name/geheim.txt") "GEHEIM"
            Copy-Item -LiteralPath (Join-Path $script:RepoRoot ".htaccess") -Destination (Join-Path $ordner ".htaccess")
            return $ordner
        }

        # Argumente ohne Leerzeichen außer in Pfaden, daher hier in Anführungszeichen.
        function Start-Hintergrund([string]$Datei, [string[]]$Argumente, [string]$Name) {
            return Start-Process -FilePath $Datei -ArgumentList $Argumente -NoNewWindow -PassThru `
                -RedirectStandardOutput (Join-Path $TestDrive "$Name.out") -RedirectStandardError (Join-Path $TestDrive "$Name.err")
        }
        function Start-Server([string]$Ordner, [int]$Port, [string]$Minuten, [string]$Name) {
            return Start-Hintergrund $script:Python.Befehl ($script:Python.Vorab + @("-X", "utf8", "`"$script:ServerSkript`"", "`"$Ordner`"", "127.0.0.1", "$Port", $Minuten, "$PID")) $Name
        }
        # Startet den Server im Vordergrund; nur für Fälle, in denen er sofort ablehnen muss.
        function Invoke-Server([string]$Ordner, [string]$Adresse, [string]$Minuten = "0.1") {
            $vorher = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                $vorab = $script:Python.Vorab
                $ausgabe = & $script:Python.Befehl @vorab -X utf8 $script:ServerSkript $Ordner $Adresse (Get-FreierPort) $Minuten $PID 2>&1 | ForEach-Object { "$_" }
                return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Ausgabe = ($ausgabe -join "`n") }
            } finally { $ErrorActionPreference = $vorher }
        }

        # Sendet eine Anfrage unverändert und liefert Status, Kopfzeilen und Inhalt.
        function Invoke-Roh([int]$Port, [string]$Pfad, [string]$Methode = "GET", [string]$HostName = "127.0.0.1:$Port", [string[]]$Kopf = @()) {
            $client = New-Object System.Net.Sockets.TcpClient
            try {
                $client.Connect("127.0.0.1", $Port)
                $client.ReceiveTimeout = 10000
                $strom = $client.GetStream()
                $text = (@("$Methode $Pfad HTTP/1.1", "Host: $HostName", "Connection: close") + $Kopf + @("", "")) -join "`r`n"
                $bytes = [System.Text.Encoding]::ASCII.GetBytes($text)
                $strom.Write($bytes, 0, $bytes.Length)
                $antwort = (New-Object System.IO.StreamReader($strom, [System.Text.Encoding]::UTF8)).ReadToEnd()
            } finally { $client.Close() }
            $teile = $antwort -split "`r`n`r`n", 2
            return [pscustomobject]@{ Status = [int]($teile[0] -split ' ')[1]; Kopf = $teile[0]; Inhalt = $teile[1] }
        }
        function Wait-Server([int]$Port, $Prozess) {
            for ($i = 0; $i -lt 150; $i++) {
                try { return Invoke-Roh $Port "/index.html" } catch { Start-Sleep -Milliseconds 200 }
                if ($Prozess.HasExited) { throw "Prozess endete vor dem Start des Servers (Exit $($Prozess.ExitCode))." }
            }
            throw "Server antwortet nicht auf Port $Port."
        }
        function Assert-Status($Antwort, [int]$Status, [string]$Fall) {
            if ($Antwort.Status -ne $Status) { throw "$Fall`: Status $($Antwort.Status) statt $Status.`n$($Antwort.Kopf)" }
            if ("$($Antwort.Kopf)$($Antwort.Inhalt)" -match 'GEHEIM') { throw "$Fall`: geschützter Inhalt ausgeliefert." }
        }

        # Startet vorschau.ps1 im Mini-Projekt, ruft $Pruefung mit dem Port auf und beendet danach
        # nur den Webserver; vorschau.ps1 muss dann selbst aufräumen. Mit -Hart wird umgekehrt nur
        # vorschau.ps1 beendet; der Webserver muss dann von selbst enden. Liefert die Ausgabe.
        function Invoke-Vorschau([string]$Name, [string[]]$Argumente, [scriptblock]$Pruefung, [switch]$Hart) {
            $projekt = New-MiniProjekt -Ziel (Join-Path $TestDrive $Name)
            foreach ($datei in @("scripts/vorschau.ps1", "scripts/vorschau-server.py", ".htaccess", "assets/js/supabase-config.js")) {
                Copy-Item -LiteralPath (Join-Path $script:RepoRoot $datei) -Destination (Join-Path $projekt $datei) -Force
            }
            $port = Get-FreierPort
            $prozess = Start-Hintergrund (Get-PwshPfad) (@("-NoProfile", "-NonInteractive", "-File", "`"$projekt/scripts/vorschau.ps1`"", "-OhneBrowser", "-Port", "$port") + $Argumente) $Name
            $server = @()
            try {
                [void](Wait-Server $port $prozess)
                $server = @(Get-Process | Where-Object { $_.Parent -and $_.Parent.Id -eq $prozess.Id -and $_.ProcessName -match 'python' })
                if ($server.Count -ne 1) { throw "Webserver als Kindprozess nicht gefunden." }
                & $Pruefung $port
                # Erst beenden, wenn vorschau.ps1 die Bereitschaft gemeldet hat.
                for ($i = 0; $i -lt 50 -and (Get-Content -Raw -Encoding utf8 (Join-Path $TestDrive "$Name.out")) -notmatch '127\.0\.0\.1:'; $i++) { Start-Sleep -Milliseconds 200 }
                if ($Hart) {
                    Stop-Process -Id $prozess.Id -Force
                    if (-not $server[0].WaitForExit(15000)) { throw "Webserver läuft nach dem harten Ende von vorschau.ps1 weiter." }
                }
            } finally {
                $server | Stop-Process -Force -ErrorAction SilentlyContinue
                if (-not $prozess.WaitForExit(20000)) { $prozess.Kill($true) }
            }
            $ausgabe = Get-Content -Raw -Encoding utf8 (Join-Path $TestDrive "$Name.out")
            if ($ausgabe -notmatch 'Vorschau gebaut: (?<ziel>.+?) \(\d+ Dateien') { throw "Ordner der Kopie nicht gemeldet:`n$ausgabe" }
            if ($Hart) { Remove-Item -LiteralPath $Matches.ziel -Recurse -Force }
            elseif (Test-Path -LiteralPath $Matches.ziel) { throw "Kopie nicht gelöscht: $($Matches.ziel)" }
            return $ausgabe
        }

        $script:Ordner = New-Ordner "server"
        $script:Port = Get-FreierPort
        $script:Server = Start-Server $script:Ordner $script:Port "10" "server"
        [void](Wait-Server $script:Port $script:Server)
    }
    AfterAll {
        if ($script:Server -and -not $script:Server.HasExited) { Stop-Process -Id $script:Server.Id -Force -ErrorAction SilentlyContinue; $script:Server.WaitForExit(5000) | Out-Null }
    }

    It "liefert nichts außerhalb des Ordners: '..' in mehreren Schreibweisen und Laufwerkspfade" {
        $absolut = (Join-Path $TestDrive "server/geheim.txt").Replace('\', '/')
        foreach ($pfad in @(
            "/../geheim.txt", "/ringbuch/../../geheim.txt", "/%2e%2e/geheim.txt", "/.%2e/geheim.txt", "/..%2fgeheim.txt",
            "/%2e%2e%2fgeheim.txt", "/..\geheim.txt", "/..%5cgeheim.txt", "/%252e%252e/geheim.txt", "/....//geheim.txt", "../geheim.txt",
            "//../geheim.txt", "/..;/geheim.txt", "/%c0%ae%c0%ae/geheim.txt", "/$absolut", "$absolut", "//$absolut", "/$($absolut.Replace(':', '%3a'))",
            "/$($absolut.Replace('/', '\'))", "file:///$absolut", "/C:/Windows/win.ini", "/C:\Windows\win.ini", "//127.0.0.1/c$/Windows/win.ini", "http://[", "/index.html%00"
        )) { Assert-Status (Invoke-Roh $script:Port $pfad) 404 $pfad }
    }

    It "liefert weder .htaccess noch andere Punktdateien und keine Ordnerlisten" {
        foreach ($pfad in @("/.htaccess", "/%2ehtaccess", "/.git/config", "/assets", "/assets/", "/assets/js/")) {
            Assert-Status (Invoke-Roh $script:Port $pfad) 404 $pfad
        }
        $start = Invoke-Roh $script:Port "/?a=1"
        if ($start.Status -ne 200 -or $start.Inhalt -ne "STARTSEITE") { throw "Startseite falsch: $($start.Kopf)" }
        $umleitung = Invoke-Roh $script:Port "/ringbuch"
        if ($umleitung.Status -ne 301 -or $umleitung.Kopf -notmatch '(?m)^Location: /ringbuch/\r?$') { throw "Ordner ohne Schrägstrich falsch: $($umleitung.Kopf)" }
        if ((Invoke-Roh $script:Port "/ringbuch/").Inhalt -ne "RINGBUCH") { throw "Startseite des Ordners fehlt." }
    }

    It "beantwortet nur den eigenen Hostnamen und nur GET und HEAD" {
        foreach ($name in @("boese.example", "boese.example:$script:Port", "localhost:$script:Port", "127.0.0.1", "")) {
            foreach ($pfad in @("/index.html", "/ringbuch")) { Assert-Status (Invoke-Roh $script:Port $pfad -HostName $name) 404 "Host '$name' $pfad" }
        }
        foreach ($methode in @("POST", "PUT", "DELETE", "OPTIONS")) { Assert-Status (Invoke-Roh $script:Port "/index.html" -Methode $methode) 501 $methode }
        $kopf = Invoke-Roh $script:Port "/ton.mp3" -Methode "HEAD"
        if ($kopf.Status -ne 200 -or $kopf.Inhalt -or $kopf.Kopf -notmatch 'Content-Length: 10') { throw "HEAD falsch: $($kopf.Kopf)" }
    }

    It "beantwortet Teilabrufe" {
        foreach ($fall in @(
            @{ Range = "bytes=0-1"; Status = 206; Bereich = "bytes 0-1/10"; Inhalt = "01" },
            @{ Range = "bytes=4-"; Status = 206; Bereich = "bytes 4-9/10"; Inhalt = "456789" },
            @{ Range = "bytes=-3"; Status = 206; Bereich = "bytes 7-9/10"; Inhalt = "789" },
            @{ Range = "bytes=8-99"; Status = 206; Bereich = "bytes 8-9/10"; Inhalt = "89" },
            @{ Range = "bytes=10-"; Status = 416; Bereich = "bytes */10"; Inhalt = "" },
            @{ Range = "bytes=-"; Status = 200; Inhalt = "0123456789" },
            @{ Range = "bytes=$('9' * 5000)-"; Status = 200; Inhalt = "0123456789" }
        )) {
            $antwort = Invoke-Roh $script:Port "/ton.mp3" -Kopf @("Range: $($fall.Range)")
            Assert-Status $antwort $fall.Status $fall.Range
            if ($antwort.Inhalt -ne $fall.Inhalt) { throw "$($fall.Range): Inhalt '$($antwort.Inhalt)' statt '$($fall.Inhalt)'." }
            if ($fall.Bereich -and -not $antwort.Kopf.Contains("Content-Range: $($fall.Bereich)")) { throw "$($fall.Range): Content-Range falsch.`n$($antwort.Kopf)" }
        }
    }

    It "setzt die Kopfzeilen der .htaccess außer HSTS, auch bei 404" {
        $soll = @([regex]::Matches((Get-Content -Raw -Encoding utf8 (Join-Path $script:RepoRoot ".htaccess")), '(?m)^\s*Header always set (\S+) "(.*)"') |
            Where-Object { $_.Groups[1].Value -ne "Strict-Transport-Security" } | ForEach-Object { "$($_.Groups[1].Value): $($_.Groups[2].Value)" })
        if (-not ($soll -match '^Content-Security-Policy: ')) { throw "Content-Security-Policy fehlt in der .htaccess." }
        foreach ($pfad in @("/index.html", "/fehlt.html")) {
            $kopf = (Invoke-Roh $script:Port $pfad).Kopf
            foreach ($zeile in ($soll + "Cache-Control: no-store")) { if (-not $kopf.Contains($zeile)) { throw "$pfad`: Kopfzeile fehlt: $zeile`n$kopf" } }
            if ($kopf -match 'Strict-Transport-Security|Python') { throw "$pfad`: unerwünschte Kopfzeile.`n$kopf" }
        }
    }

    It "lehnt 0.0.0.0, öffentliche und fehlerhafte Adressen in beiden Skripten ab" {
        $projekt = New-MiniProjekt -Ziel (Join-Path $TestDrive "adressen")
        $vorschau = Join-Path $script:RepoRoot "scripts/vorschau.ps1"
        foreach ($adresse in @("0.0.0.0", "8.8.8.8", "172.32.0.1", "169.254.1.1", "192.168.1", "10.0.0.256", "010.0.0.1", "::", "localhost", "")) {
            # -NurBauen: Selbst bei einem Fehler in der Prüfung startet hier kein Server.
            $meldung = ""
            try { $ziel = & $vorschau -Projekt $projekt -NurBauen -WlanAdresse $adresse 6>$null; Remove-Item -LiteralPath $ziel -Recurse -Force } catch { $meldung = "$_" }
            if ($meldung -notmatch "nur die private IPv4-Adresse") { throw "vorschau.ps1 lehnt '$adresse' nicht ab: $meldung" }
            if ($adresse) { Assert-Fehlschlag (Invoke-Server $script:Ordner $adresse) "Nur 127\.0\.0\.1 oder eine private IPv4-Adresse" }
        }
        foreach ($adresse in @("10.0.0.1", "172.16.0.1", "192.168.0.1")) {
            $ziel = & $vorschau -Projekt $projekt -NurBauen -WlanAdresse $adresse 6>$null
            try {
                if ((Get-Content -Raw -LiteralPath (Join-Path $ziel "assets/js/supabase-config.js")) -notmatch 'url: "", publishableKey: ""') { throw "Supabase nicht abgeschaltet ($adresse)." }
            } finally { Remove-Item -LiteralPath $ziel -Recurse -Force }
        }
    }

    It "startet nicht mit echter Supabase-Konfiguration und nicht ohne Kopfzeilen" {
        $ordner = New-Ordner "konfiguration"
        Copy-Item -LiteralPath (Join-Path $script:RepoRoot "assets/js/supabase-config.js") -Destination (Join-Path $ordner "assets/js/supabase-config.js") -Force
        Assert-Fehlschlag (Invoke-Server $ordner "127.0.0.1") "Supabase ist in diesem Ordner nicht abgeschaltet"
        # Leere Konfiguration nur im Kommentar, echte darunter.
        Write-Utf8Datei (Join-Path $ordner "assets/js/supabase-config.js") "$($script:LeereKonfiguration -replace '(?m)^window', '// window')window.SUPABASE_CONFIG = Object.freeze({ url: `"https://beispiel.example`", publishableKey: `"x`" });`n"
        Assert-Fehlschlag (Invoke-Server $ordner "127.0.0.1") "Supabase ist in diesem Ordner nicht abgeschaltet"
        $ordner = New-Ordner "kopfzeilen"
        Write-Utf8Datei (Join-Path $ordner ".htaccess") "Options -Indexes`n"
        Assert-Fehlschlag (Invoke-Server $ordner "127.0.0.1") "Keine Kopfzeilen in der \.htaccess"
    }

    It "begrenzt die Laufzeit auf mehr als 0 bis 120 Minuten" {
        foreach ($minuten in @("0", "-1", "120.1", "inf", "nan")) {
            Assert-Fehlschlag (Invoke-Server $script:Ordner "127.0.0.1" $minuten) "MINUTEN: .+ 120\."
        }
    }

    It "endet, wenn vorschau.ps1 hart beendet wird" {
        [void](Invoke-Vorschau "hart" @("-WlanAdresse", "127.0.0.1") { } -Hart)
    }

    It "endet nach der angegebenen Zeit von selbst" {
        $port = Get-FreierPort
        $prozess = Start-Server $script:Ordner $port "0.05" "ende"
        try {
            [void](Wait-Server $port $prozess)
            if (-not $prozess.WaitForExit(20000)) { throw "Server läuft nach Ablauf der Zeit weiter." }
        } finally { if (-not $prozess.HasExited) { Stop-Process -Id $prozess.Id -Force } }
    }

    It "startet mit -WlanAdresse den eigenen Server nur auf dieser Adresse, ohne Supabase, und räumt auf" {
        $ausgabe = Invoke-Vorschau "mit-schalter" @("-WlanAdresse", "127.0.0.1") {
            param($Port)
            $antwort = Invoke-Roh $Port "/assets/js/supabase-config.js"
            if ($antwort.Kopf -notmatch '(?m)^Server: Vorschau') { throw "Falscher Server: $($antwort.Kopf)" }
            if ($antwort.Inhalt -notmatch 'url: "", publishableKey: ""') { throw "Supabase nicht abgeschaltet:`n$($antwort.Inhalt)" }
            # 127.0.0.2 wäre nur erreichbar, wenn der Server auf allen Adressen lauschte.
            $client = New-Object System.Net.Sockets.TcpClient
            try { $client.Connect("127.0.0.2", $Port); $offen = $true } catch { $offen = $false } finally { $client.Close() }
            if ($offen) { throw "Server lauscht nicht nur auf der angegebenen Adresse." }
        }
        if ($ausgabe -notmatch 'endet nach 120 Minuten von selbst') { throw "Hinweis auf das Ende fehlt:`n$ausgabe" }
    }

    It "startet ohne den Schalter wie bisher python -m http.server auf 127.0.0.1, ohne Supabase" {
        $ausgabe = Invoke-Vorschau "ohne-schalter" @() {
            param($Port)
            $antwort = Invoke-Roh $Port "/assets/js/supabase-config.js"
            if ($antwort.Kopf -notmatch '(?m)^Server: SimpleHTTP') { throw "Falscher Server: $($antwort.Kopf)" }
            if ($antwort.Inhalt -notmatch 'url: "", publishableKey: ""') { throw "Supabase nicht abgeschaltet:`n$($antwort.Inhalt)" }
        }
        if ($ausgabe -notmatch '(?m)^Vorschau l.+uft: http://127\.0\.0\.1:\d+/index\.html \(nur 127\.0\.0\.1\)\. Beenden mit Strg\+C\.' -or $ausgabe -match 'Handy') { throw "Ausgabe geändert:`n$ausgabe" }
    }
}
