<#
Zweck:
    Prüft nach einem FTP-Upload je Datei per HTTPS, ob der Webspace dem
    Upload-Paket (ZIP aus build-upload.ps1) entspricht (R122 Phase B).
    Ergänzt live-pruefen.ps1: auch CSS, Bilder, Schriften, Audio und Video.

Nur lesend:
    Nur HTTP GET, nacheinander, höchstens ein Abruf je Sekunde (-PauseMs). Kein
    FTP, kein Supabase, keine Zugangsdaten. Das Skript schreibt keine Datei.
    Zeigt der Hoster trotzdem seine Prüfseite (Status 200 statt des Inhalts),
    wartet das Skript (-PruefseitePauseMs) und wiederholt den Abruf einmal.
    Bleibt sie, ruft es nichts mehr ab: "NICHT ABRUFBAR (Prüfseite)", Exit 1.

Welche Dateien (genau eine Angabe):
    -Vergleichsstand  Tag (oder Commit) der Fassung, die vor dem Upload live
                      war. Geprüft werden alle Dateien des Pakets, die dort
                      fehlen oder anders sind (Text ohne Unterschied der
                      Zeilenenden). Dateien, die Git nicht führt (.gitignore,
                      Podcast-MP3), werden immer geprüft und getrennt gezählt;
                      bleiben nur sie übrig, bricht das Skript ab.
    -Liste            Feste Liste: Textdatei, ein Pfad je Zeile, # Kommentar.
    -Alle             Alle Dateien des Pakets.
    UPLOAD-MANIFEST.txt gehört nicht auf den Webspace, .htaccess ist per HTTPS
    gesperrt; beide werden nie verglichen (.htaccess: -Wirkung).
    Nicht erkannt werden Dateien, die nur auf dem Webspace liegen: überzählige,
    im Paket entfallene und bei umbenannten Dateien der alte Name.

Vergleich:
    Sollwert sind die Bytes im ZIP. Textdateien werden auf beiden Seiten auf LF
    normalisiert, alle anderen byteweise verglichen. Weicht eine Textdatei nur
    in den Release-Rückfallwerten ab (Version, Datum, Seitenzahl), lautet das
    Ergebnis "GLEICH OHNE RÜCKFALLWERTE"; das zählt als gleich und wird
    in der Schlusszeile genannt, denn es kann auch ein vergessener Upload sein.
    Für story/current/ gilt die Ausnahme nicht. Die Regeln stehen in gemeinsam.ps1, gemeinsam mit
    live-pruefen.ps1. Das ZIP selbst prüft pruefe-paket.ps1 gegen sein Manifest.

-Wirkung (Wirkung der .htaccess):
    llms.txt und sitemap.xml mit charset=utf-8, X-Robots-Tag noindex für
    story/current/fahrt-zum-kunden.html, Startseite mit Status 200; .htaccess
    selbst mit Status 403 (nur Hinweis).

Aufruf:
    ./scripts/pruefe-upload-https.ps1 -Zip "output/ftp/<Paket>.zip" -Vergleichsstand <letzter Live-Tag> -ErwartetHash <SHA-256 des ZIP> -Wirkung

Exit-Code:
    0  alles gleich (und Wirkung erfüllt)
    1  mindestens eine Abweichung oder Datei nicht abrufbar
    2  Abbruch ohne Prüfung (Angabe, ZIP, Prüfsumme, Vergleichsstand oder Liste
       unbrauchbar, oder keine Datei zu prüfen). Ausnahme: Text statt Zahl bei
       einer Zahlenangabe weist PowerShell selbst mit Exit 1 ab.
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$Zip = "",
    [string]$Vergleichsstand = "",
    [string]$Liste = "",
    [switch]$Alle,
    [switch]$Wirkung,
    [string]$ErwartetHash = "",
    [string]$BasisUrl = "https://berndmarnau.de/relingit",
    [string]$Projekt = "",
    [int]$PauseMs = 1000,
    [int]$PruefseitePauseMs = 30000,
    [int]$TimeoutSek = 120,
    # Fängt Tippfehler in Parameternamen ab, damit sie mit Exit 2 enden.
    [Parameter(ValueFromRemainingArguments)][string[]]$Unbekannt = @()
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem
. (Join-Path $PSScriptRoot "gemeinsam.ps1")
if (-not $Projekt) { $Projekt = Split-Path -Parent $PSScriptRoot }
$textEndungen = @('.html', '.htm', '.css', '.js', '.txt', '.xml', '.svg', '.json', '.md')
$nieVergleichen = @('UPLOAD-MANIFEST.txt', '.htaccess')

function Stop-OhnePruefung([string]$Meldung) {
    Write-Output "Abbruch, keine Prüfung: $Meldung"
    exit 2
}

function Get-Jetzt { [datetime]::Now.ToString("yyyy-MM-ddTHH:mm:sszzz", [cultureinfo]::InvariantCulture) }

function Test-Textdatei([string]$Name) {
    return $textEndungen -contains [System.IO.Path]::GetExtension($Name).ToLowerInvariant()
}

# Liest alle Dateien des ZIP in den Speicher: Name (mit /) -> Bytes.
function Read-ZipBytes([string]$Pfad) {
    $ergebnis = [ordered]@{}
    $archiv = [System.IO.Compression.ZipFile]::OpenRead($Pfad)
    try {
        foreach ($eintrag in $archiv.Entries) {
            $name = $eintrag.FullName.Replace('\', '/')
            if ($name.EndsWith('/')) { continue }
            $puffer = [System.IO.MemoryStream]::new()
            $strom = $eintrag.Open()
            try { $strom.CopyTo($puffer) } finally { $strom.Dispose() }
            $ergebnis[$name] = $puffer.ToArray()
        }
    } finally {
        $archiv.Dispose()
    }
    return $ergebnis
}

# Git-Kennung (Blob) von Bytes: Vergleich mit git ls-tree, ohne den Inhalt aus Git zu lesen.
function Get-BlobKennung([byte[]]$Bytes) {
    if ($null -eq $Bytes) { $Bytes = [byte[]]::new(0) }
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        [byte[]]$kopf = [System.Text.Encoding]::ASCII.GetBytes("blob $($Bytes.Length)`0")
        $null = $sha.TransformBlock($kopf, 0, $kopf.Length, $null, 0)
        $null = $sha.TransformFinalBlock($Bytes, 0, $Bytes.Length)
        return [System.Convert]::ToHexString($sha.Hash).ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

# Git im Projekt; Pfade mit Umlauten unverändert und als UTF-8 gelesen.
function Invoke-GitLesend([string[]]$Argumente) {
    $kodierung = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
        return & git -C $Projekt -c core.quotepath=false @Argumente 2>$null
    } finally {
        [Console]::OutputEncoding = $kodierung
    }
}

# Dateien eines Git-Stands: Pfad -> Blob-Kennung; $null, wenn es den Stand nicht gibt.
function Get-GitDateien([string]$Stand) {
    $commit = Invoke-GitLesend @("rev-parse", "--verify", "--quiet", "$Stand^{commit}")
    if ($LASTEXITCODE -ne 0 -or -not $commit) { return $null }
    $baum = Invoke-GitLesend @("ls-tree", "-r", "--full-tree", $commit)
    if ($LASTEXITCODE -ne 0) { return $null }
    $dateien = [System.Collections.Generic.Dictionary[string, string]]::new()
    foreach ($zeile in $baum) {
        $treffer = [regex]::Match($zeile, '^\d+ blob (?<id>[0-9a-f]+)\t(?<pfad>.+)$')
        if ($treffer.Success) { $dateien[$treffer.Groups['pfad'].Value] = $treffer.Groups['id'].Value }
    }
    return $dateien
}

# Ein GET ohne Cache; Status 0, wenn keine Antwort kam.
function Invoke-Einzelabruf([string]$Adresse) {
    $zeit = Get-Jetzt
    try {
        $antwort = $client.GetAsync($Adresse).GetAwaiter().GetResult()
        try {
            $koepfe = @{}
            foreach ($k in @($antwort.Headers) + @($antwort.Content.Headers)) { $koepfe[$k.Key.ToLowerInvariant()] = $k.Value -join ', ' }
            $bytes = $antwort.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
            $http = "$([int]$antwort.StatusCode)"
            $ziel = $antwort.RequestMessage.RequestUri
            if ($ziel.AbsoluteUri -ne ([uri]$Adresse).AbsoluteUri) { $http += ", umgeleitet nach $($ziel.GetLeftPart([System.UriPartial]::Path))" }
            return [pscustomobject]@{ Status = [int]$antwort.StatusCode; Bytes = $bytes; Koepfe = $koepfe; Zeit = $zeit; Http = $http; Pruefseite = $false }
        } finally {
            $antwort.Dispose()
        }
    } catch {
        return [pscustomobject]@{ Status = 0; Bytes = $null; Koepfe = @{}; Zeit = $zeit; Http = "Fehler: $($_.Exception.GetBaseException().Message)"; Pruefseite = $false }
    }
}

# Abruf vom Webspace, gedrosselt, wie Get-VomWebspace in live-pruefen.ps1: bei der Prüfseite
# des Hosters einmal wiederholen, danach nichts mehr abrufen (es verlängert die Sperre nur).
$script:gesperrt = $false
function Invoke-Abruf([string]$Pfad) {
    $adresse = "$basis/$((($Pfad -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/')?nc=$nonce"
    $http = "nicht abgerufen"
    if (-not $script:gesperrt) {
        foreach ($pause in $PauseMs, $PruefseitePauseMs) {
            Start-Sleep -Milliseconds $pause
            $abruf = Invoke-Einzelabruf $adresse
            if (-not (Test-HosterPruefseiteBytes $abruf.Bytes)) { return $abruf }
        }
        $script:gesperrt = $true
        $http = $abruf.Http
    }
    # Ohne Inhalt und Kopfzeilen: Was die Prüfseite sendet, sagt nichts über die Live-Seite.
    return [pscustomobject]@{ Status = 0; Bytes = $null; Koepfe = @{}; Zeit = (Get-Jetzt); Http = $http; Pruefseite = $true }
}

# --- Eingaben lesen ---------------------------------------------------------

if ($Unbekannt.Count -gt 0) { Stop-OhnePruefung "Unbekannte Angabe: $($Unbekannt -join ' ')" }
if ($PauseMs -lt 0 -or $PruefseitePauseMs -lt 0 -or $TimeoutSek -le 0) { Stop-OhnePruefung "Pausen dürfen nicht negativ sein, -TimeoutSek muss größer als 0 sein." }
if ($BasisUrl -notmatch '^https?://[^/\s]+') { Stop-OhnePruefung "Basisadresse ist keine Webadresse: $BasisUrl" }
if (@($Vergleichsstand, $Liste, $Alle.IsPresent | Where-Object { $_ }).Count -ne 1) {
    Stop-OhnePruefung "Genau eine Angabe nötig: -Vergleichsstand, -Liste oder -Alle."
}
if (-not $Zip -or -not (Test-Path -LiteralPath $Zip -PathType Leaf)) { Stop-OhnePruefung "ZIP fehlt: $Zip" }
$zipPfad = (Get-Item -LiteralPath $Zip -Force).FullName
$zipHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zipPfad).Hash.ToUpperInvariant()
if ($ErwartetHash -and $zipHash -ne $ErwartetHash.Trim().ToUpperInvariant()) {
    Stop-OhnePruefung "SHA-256 des ZIP ist $zipHash, erwartet $ErwartetHash"
}
try { $paket = Read-ZipBytes $zipPfad } catch { Stop-OhnePruefung "ZIP nicht lesbar: $($_.Exception.Message)" }

if ($Liste) {
    if (-not (Test-Path -LiteralPath $Liste -PathType Leaf)) { Stop-OhnePruefung "Liste fehlt: $Liste" }
    $dateien = @(Get-Content -LiteralPath $Liste -Encoding utf8 | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
    $fehlend = @($dateien | Where-Object { -not $paket.Contains($_) })
    if ($fehlend.Count -gt 0) { Stop-OhnePruefung "nicht im ZIP: $($fehlend -join ', ')" }
    $auswahl = "Liste $(Split-Path -Leaf $Liste)"
} elseif ($Vergleichsstand) {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Stop-OhnePruefung "git fehlt; -Liste oder -Alle verwenden." }
    $alt = Get-GitDateien $Vergleichsstand
    if ($null -eq $alt) { Stop-OhnePruefung "Vergleichsstand in Git nicht gefunden: $Vergleichsstand (git fetch --tags)" }
    $neu = [System.Collections.Generic.List[string]]::new()
    $dateien = @(foreach ($name in $paket.Keys) {
        if ($name -in $nieVergleichen) { continue }
        if (-not $alt.ContainsKey($name)) { $neu.Add($name); $name; continue }
        $gleich = (Get-BlobKennung $paket[$name]) -eq $alt[$name]
        if (-not $gleich -and (Test-Textdatei $name) -and $paket[$name].Length -gt 0) {
            $gleich = (Get-BlobKennung (ConvertTo-LfBytes $paket[$name])) -eq $alt[$name]
        }
        if (-not $gleich) { $name }
    })
    # Was Git nicht führt (.gitignore, Podcast-MP3), fehlt in jedem Tag und sagt nichts darüber,
    # ob der Vergleichsstand stimmt. check-ignore: Exit 1 heißt keine solche Datei.
    $ohneGit = @()
    if ($neu.Count -gt 0) {
        $ohneGit = @(Invoke-GitLesend (@("check-ignore", "--") + $neu))
        if ($LASTEXITCODE -gt 1) { Stop-OhnePruefung "git check-ignore fehlgeschlagen (Exit $LASTEXITCODE)" }
    }
    $auswahl = "gegenüber ${Vergleichsstand}: $($neu.Count - $ohneGit.Count) neu, $($dateien.Count - $neu.Count) geändert, $($ohneGit.Count) nicht in Git geführt"
    if ($dateien.Count -gt 0 -and $dateien.Count -eq $ohneGit.Count) {
        Stop-OhnePruefung "$auswahl. Falscher Vergleichsstand? Es gilt die Fassung, die vor dem Upload live war. Für einen reinen Audio-Upload -Liste verwenden."
    }
} else {
    $dateien = @($paket.Keys)
    $auswahl = "alle Dateien des Pakets"
}
$dateien = @($dateien | Where-Object { $_ -notin $nieVergleichen })
if ($dateien.Count -eq 0) { Stop-OhnePruefung "Keine Datei zu prüfen ($auswahl). Als Vergleichsstand gilt die Fassung, die vor dem Upload live war." }
$ungeprueft = @($paket.Keys | Where-Object { $_ -notin $nieVergleichen -and $_ -notin $dateien }).Count

# --- Abruf und Vergleich ----------------------------------------------------

$basis = $BasisUrl.TrimEnd('/')
$nonce = [datetime]::UtcNow.ToString("yyyyMMddHHmmssfff", [cultureinfo]::InvariantCulture)
$client = [System.Net.Http.HttpClient]::new()
$client.Timeout = [timespan]::FromSeconds($TimeoutSek)
$client.DefaultRequestHeaders.UserAgent.ParseAdd("relingit-pruefe-upload-https/1.0")
$null = $client.DefaultRequestHeaders.TryAddWithoutValidation("Cache-Control", "no-cache")
$null = $client.DefaultRequestHeaders.TryAddWithoutValidation("Pragma", "no-cache")

# Nur Dateinamen, keine lokalen Pfade: Die Ausgabe kommt in öffentliche Berichte.
Write-Output "# Upload-Prüfung per HTTPS"
Write-Output ""
Write-Output "| | Wert |"
Write-Output "|---|---|"
Write-Output "| Basisadresse | $basis |"
Write-Output "| ZIP | ``$(Split-Path -Leaf $zipPfad)`` |"
Write-Output "| SHA-256 ZIP | ``$zipHash``$(if ($ErwartetHash) { ' (wie erwartet)' }) |"
Write-Output "| Auswahl | $auswahl |"
Write-Output "| Zu prüfen | $($dateien.Count) Dateien; $ungeprueft weitere im Paket nicht geprüft |"
Write-Output "| Beginn | $(Get-Jetzt) |"
Write-Output ""
Write-Output "| Nr. | Datei | Soll (SHA-256, 16) | Ist (SHA-256, 16) | HTTP | Ergebnis | Zeitstempel |"
Write-Output "|---|---|---|---|---|---|---|"

$gleichGenau = 0; $ohneRueckfall = [System.Collections.Generic.List[string]]::new(); $abweichung = 0; $nichtAbrufbar = 0; $nr = 0
foreach ($datei in $dateien) {
    $nr++
    $text = Test-Textdatei $datei
    $soll = (Get-BytesHash -Bytes $paket[$datei] -Text:$text).Hash
    $abruf = Invoke-Abruf $datei
    $istKurz = "-"
    if ($abruf.Status -eq 200) {
        $ist = (Get-BytesHash -Bytes $abruf.Bytes -Text:$text).Hash
        $istKurz = "``$($ist.Substring(0, 16))``"
        if ($ist -eq $soll) {
            $ergebnis = "GLEICH"; $gleichGenau++
        } elseif ($text -and $datei -notlike "story/current/*" -and (Get-BytesHash -Bytes $abruf.Bytes -OhneRueckfallwerte).Hash -eq (Get-BytesHash -Bytes $paket[$datei] -OhneRueckfallwerte).Hash) {
            $ergebnis = "GLEICH OHNE RÜCKFALLWERTE"; $ohneRueckfall.Add($datei)
        } else {
            $ergebnis = "ABWEICHUNG"; $abweichung++
        }
    } else {
        $ergebnis = if ($abruf.Pruefseite) { "NICHT ABRUFBAR (Prüfseite)" } else { "NICHT ABRUFBAR" }
        $nichtAbrufbar++
    }
    Write-Output "| $nr | ``$datei`` | ``$($soll.Substring(0, 16))`` | $istKurz | $($abruf.Http) | $ergebnis | $($abruf.Zeit) |"
}

function Get-Punktergebnis($Abruf, [bool]$Erfuellt, [string]$Sonst) {
    if ($Abruf.Pruefseite) { return "NICHT ABRUFBAR (Prüfseite)" }
    if ($Erfuellt) { return "OK" }
    return $Sonst
}

$wirkungFehler = 0
if ($Wirkung) {
    Write-Output ""
    Write-Output "## Wirkung der .htaccess"
    Write-Output ""
    Write-Output "| Prüfpunkt | Soll | Ist | Ergebnis | Zeitstempel |"
    Write-Output "|---|---|---|---|---|"
    $punkte = @(
        @{ Pfad = "llms.txt"; Kopf = "content-type"; Soll = "charset=utf-8" }
        @{ Pfad = "sitemap.xml"; Kopf = "content-type"; Soll = "charset=utf-8" }
        @{ Pfad = "story/current/fahrt-zum-kunden.html"; Kopf = "x-robots-tag"; Soll = "noindex" }
    )
    foreach ($punkt in $punkte) {
        $abruf = Invoke-Abruf $punkt.Pfad
        $wert = if ($abruf.Koepfe.ContainsKey($punkt.Kopf)) { $abruf.Koepfe[$punkt.Kopf] } else { "-" }
        $ergebnis = Get-Punktergebnis $abruf ($abruf.Status -eq 200 -and $wert.ToLowerInvariant().Contains($punkt.Soll)) "ABWEICHUNG"
        if ($ergebnis -ne "OK") { $wirkungFehler++ }
        Write-Output "| ``$($punkt.Pfad)`` $($punkt.Kopf) | HTTP 200, $($punkt.Soll) | HTTP $($abruf.Http), $wert | $ergebnis | $($abruf.Zeit) |"
    }
    $abruf = Invoke-Abruf ""
    $ergebnis = Get-Punktergebnis $abruf ($abruf.Status -eq 200) "ABWEICHUNG"
    if ($ergebnis -ne "OK") { $wirkungFehler++ }
    Write-Output "| Startseite | HTTP 200 | HTTP $($abruf.Http) | $ergebnis | $($abruf.Zeit) |"
    # Ein anderer Status ist nur ein Hinweis, eine Prüfseite dagegen ein unvollständiger Lauf.
    $abruf = Invoke-Abruf ".htaccess"
    if ($abruf.Pruefseite) { $wirkungFehler++ }
    Write-Output "| ``.htaccess`` gesperrt | HTTP 403 | HTTP $($abruf.Http) | $(Get-Punktergebnis $abruf ($abruf.Status -eq 403) 'HINWEIS') | $($abruf.Zeit) |"
}
$client.Dispose()

# --- Zusammenfassung --------------------------------------------------------

Write-Output ""
Write-Output "## Zusammenfassung"
Write-Output ""
Write-Output "- Ende: $(Get-Jetzt)"
Write-Output "- Dateien: $($dateien.Count); gleich $gleichGenau, gleich ohne Rückfallwerte $($ohneRueckfall.Count), Abweichung $abweichung, nicht abrufbar $nichtAbrufbar"
if ($Wirkung) { Write-Output "- Wirkung der .htaccess: $(if ($wirkungFehler -eq 0) { 'OK' } else { "$wirkungFehler Abweichung(en) oder nicht abrufbar" })" }
if ($script:gesperrt) { Write-Output "- Der Hoster zeigt seine Prüfseite; danach wurde nichts mehr abgerufen. Das ist keine Aussage über den Inhalt der Live-Seite. Später wiederholen." }
$zusatz = ""
if ($ohneRueckfall.Count -gt 0) {
    $zusatz = ", davon $($ohneRueckfall.Count) nur ohne Rückfallwerte gleich: ``$($ohneRueckfall -join '`, `')``, Upload dieser Dateien prüfen"
}
$gleich = $gleichGenau + $ohneRueckfall.Count
if ($abweichung + $nichtAbrufbar + $wirkungFehler -gt 0) {
    Write-Output "- Ergebnis: **ABWEICHUNG**, $gleich von $($dateien.Count) gleich$zusatz"
    exit 1
}
Write-Output "- Ergebnis: OK, $gleich von $($dateien.Count) gleich$zusatz"
exit 0
