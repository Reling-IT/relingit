<#
Zweck:
    Lokale Vorschau der Website aus dem aktuellen Zweig, damit Bernd eine
    Version vor der Freigabe selbst sichten kann (Tore G3 bis G5, siehe
    docs/FREIGABE.md). Kein FTP, keine Zugangsdaten, kein Netzwerkzugriff
    außer dem lokalen Webserver auf 127.0.0.1 (mit -WlanAdresse: auf dieser
    privaten Adresse, für die Sichtung am Handy).

Eingabe:
    -Projekt     Projektordner (Standard: Ordner über scripts/).
    -Port        Port des lokalen Servers (Standard 8043).
    -Pdf         Öffnet zusätzlich story/current/geschichte.pdf aus der Kopie.
    -OhneBrowser Startet nur den Server, öffnet keinen Browser.
    -NurBauen    Baut nur die Kopie, gibt den Pfad aus und startet keinen Server.
    -WlanAdresse Private IPv4-Adresse dieses Rechners für die Sichtung am Handy.
                 Das Skript rät sie nicht und lehnt 0.0.0.0 und öffentliche
                 Adressen ab. Supabase bleibt auch hier abgeschaltet.

Ablauf und Ausgabe:
    1. Kopiert die öffentlichen Dateien (Get-PaketDateien aus
       scripts/gemeinsam.ps1, dieselbe Liste wie im FTP-Paket) in einen neuen Ordner unter dem
       Temp-Verzeichnis des Benutzers, außerhalb des Repositorys. Fehlende
       Dateien (z. B. die Podcast-MP3, die nicht im Repository liegen) werden
       mit Hinweis übersprungen; nur ohne index.html bricht das Skript ab.
    2. Ersetzt in der Kopie assets/js/supabase-config.js durch eine leere
       Konfiguration. Die Seiten zeigen damit die lokale Rückfallfassung
       dieses Zweigs und rufen Supabase nicht auf.
    3. Startet python -m http.server nur auf 127.0.0.1 und öffnet
       http://127.0.0.1:<Port>/index.html im Standardbrowser.
       Mit -WlanAdresse startet stattdessen scripts/vorschau-server.py nur auf
       dieser Adresse und endet nach 120 Minuten von selbst, ebenso wenn
       dieses Skript hart beendet wird (dann bleibt die Kopie liegen).
    4. Strg+C beendet den Server; die temporäre Kopie wird gelöscht.
#>
param(
    [string]$Projekt = "",
    [ValidateRange(1024, 65535)]
    [int]$Port = 8043,
    [switch]$Pdf,
    [switch]$OhneBrowser,
    [switch]$NurBauen,
    [string]$WlanAdresse = ""
)

$ErrorActionPreference = "Stop"
# Nur mit -WlanAdresse: 127.0.0.1 (für Tests) oder ein privates Netz (10/8, 172.16/12, 192.168/16).
$handy = $PSBoundParameters.ContainsKey("WlanAdresse")
$handyMinuten = 120
$ip = $null
if ($handy -and ($WlanAdresse -notmatch '\A(127\.0\.0\.1|(10\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[01])|192\.168)\.[0-9]{1,3}\.[0-9]{1,3})\z' -or
        -not [System.Net.IPAddress]::TryParse($WlanAdresse, [ref]$ip) -or $ip.ToString() -ne $WlanAdresse)) {
    throw "-WlanAdresse: nur die private IPv4-Adresse dieses Rechners, nie 0.0.0.0 oder eine öffentliche Adresse."
}
if (-not $Projekt) { $Projekt = Split-Path -Parent $PSScriptRoot }
$Projekt = (Resolve-Path -LiteralPath $Projekt).Path

# Dateiliste aus scripts/gemeinsam.ps1, dieselbe wie im FTP-Paket (build-upload.ps1).
$gemeinsam = Join-Path $Projekt "scripts/gemeinsam.ps1"
if (-not (Test-Path -LiteralPath $gemeinsam)) { throw "scripts/gemeinsam.ps1 fehlt; die Dateiliste wird von dort gelesen." }
. $gemeinsam
$dateien = @(Get-PaketDateien -Projekt $Projekt)
if ($dateien.Count -eq 0) { throw "Dateiliste aus scripts/gemeinsam.ps1 ist leer." }

# Zielordner im Temp-Verzeichnis, sicher außerhalb des Projekts.
$tempBasis = [System.IO.Path]::GetTempPath()
$ziel = Join-Path $tempBasis ("relingit-vorschau-" + (Get-Date).ToString("yyyyMMdd-HHmmss") + "-" + [guid]::NewGuid().ToString("N").Substring(0, 6))
$zielVoll = [System.IO.Path]::GetFullPath($ziel)
if ($zielVoll.StartsWith($Projekt.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Temp-Verzeichnis liegt im Projekt ($zielVoll); Vorschau abgebrochen."
}
New-Item -ItemType Directory -Path $ziel | Out-Null

$kopiert = 0
$uebersprungen = @()
foreach ($relativ in $dateien) {
    $quelle = Join-Path $Projekt $relativ
    if (-not (Test-Path -LiteralPath $quelle -PathType Leaf)) {
        if ($relativ -eq "index.html") {
            Remove-Item -LiteralPath $ziel -Recurse -Force
            throw "Datei fehlt: $relativ"
        }
        $uebersprungen += $relativ
        continue
    }
    $zielDatei = Join-Path $ziel $relativ
    New-Item -ItemType Directory -Path (Split-Path -Parent $zielDatei) -Force | Out-Null
    Copy-Item -LiteralPath $quelle -Destination $zielDatei
    $kopiert++
}

# Leere Supabase-Konfiguration: Die Seiten nutzen die lokale Rückfallfassung. Text ohne Umlaute, weil
# vorschau-server.py ihn bytegenau vergleicht und PowerShell 5.1 Umlaute in dieser Datei falsch liest.
$leereKonfiguration = "// Lokale Vorschau (scripts/vorschau.ps1): ohne Supabase, Seiten zeigen die lokale Kopie.`nwindow.SUPABASE_CONFIG = Object.freeze({ url: `"`", publishableKey: `"`" });`n"
[System.IO.File]::WriteAllText((Join-Path $ziel "assets/js/supabase-config.js"), $leereKonfiguration, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "Vorschau gebaut: $ziel ($kopiert Dateien, Supabase in der Kopie abgeschaltet)."
if ($uebersprungen.Count -gt 0) {
    Write-Host "Hinweis: $($uebersprungen.Count) Datei(en) nicht vorhanden, übersprungen: $($uebersprungen -join ', '). Podcast-MP3 liegen nicht im Repository; ohne sie zeigt der Player nur die Darstellung."
}
if ($NurBauen) {
    Write-Output $ziel
    return
}

# Python suchen (python oder python3); der Server lauscht nur auf 127.0.0.1.
$python = Get-Command python, python3 -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $python) {
    Remove-Item -LiteralPath $ziel -Recurse -Force
    throw "Python nicht gefunden. Für die Vorschau wird python -m http.server benötigt."
}
# Port frei? Probeweise auf 127.0.0.1 binden und sofort wieder freigeben.
$belegt = $false
if ($handy) {
    # Nur binden, nicht lauschen: Sonst könnte die Firewall nach PowerShell statt nach Python fragen.
    $probe = [System.Net.Sockets.Socket]::new([System.Net.Sockets.AddressFamily]::InterNetwork, [System.Net.Sockets.SocketType]::Stream, [System.Net.Sockets.ProtocolType]::Tcp)
    try { $probe.Bind([System.Net.IPEndPoint]::new($ip, $Port)) } catch { $belegt = $true } finally { $probe.Dispose() }
    if ($belegt) {
        Remove-Item -LiteralPath $ziel -Recurse -Force
        throw "Port $Port ist auf dieser Adresse belegt, oder die Adresse gehört nicht zu diesem Rechner."
    }
} else {
    $probe = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $Port)
    try { $probe.Start() } catch { $belegt = $true } finally { $probe.Stop() }
}
if ($belegt) {
    Remove-Item -LiteralPath $ziel -Recurse -Force
    throw "Port $Port ist belegt. Bitte mit -Port einen anderen Port wählen."
}

$hostName = "127.0.0.1"
$abruf = @{}
$argumente = @("-m", "http.server", "$Port", "--bind", "127.0.0.1", "--directory", "`"$ziel`"")
if ($handy) {
    $hostName = $WlanAdresse
    # Ein eingerichteter Proxy kennt die WLAN-Adresse nicht (Windows PowerShell 5.1 hat den Parameter nicht).
    if ($PSVersionTable.PSVersion.Major -ge 6) { $abruf.NoProxy = $true }
    $argumente = @("-X", "utf8", "`"$(Join-Path $PSScriptRoot "vorschau-server.py")`"", "`"$ziel`"", $WlanAdresse, "$Port", "$handyMinuten", "$PID")
}
$server = Start-Process -FilePath $python.Source -ArgumentList $argumente -NoNewWindow -PassThru
try {
    $adresse = "http://${hostName}:$Port/index.html"
    $bereit = $false
    for ($i = 0; $i -lt 50 -and -not $server.HasExited; $i++) {
        try {
            $antwort = Invoke-WebRequest -Uri $adresse -UseBasicParsing -TimeoutSec 2 @abruf
            if ($antwort.StatusCode -eq 200) { $bereit = $true; break }
        } catch { Start-Sleep -Milliseconds 200 }
    }
    if (-not $bereit) { throw "Lokaler Server antwortet nicht unter $adresse." }
    Write-Host "Vorschau läuft: $adresse (nur $hostName). Beenden mit Strg+C."
    if ($handy) { Write-Host "Am Handy im selben WLAN öffnen: http://${hostName}:$Port/ (endet nach $handyMinuten Minuten von selbst)." }
    if (-not $OhneBrowser) {
        Start-Process $adresse
        if ($Pdf) { Start-Process "http://${hostName}:$Port/story/current/geschichte.pdf" }
    }
    while (-not $server.HasExited) { Start-Sleep -Milliseconds 500 }
    Write-Host "Server wurde beendet."
} finally {
    if (-not $server.HasExited) { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue; $server.WaitForExit(5000) | Out-Null }
    Remove-Item -LiteralPath $ziel -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "Vorschau beendet, temporäre Kopie gelöscht."
}
