<#
Zweck:
    Prüft vor der Freigabe einer neuen Version die automatisierbaren Tore aus
    docs/freigabe.yaml (G1 Code, G2 Kommentare, G6 Lokal, G7 Git) und
    schreibt den Freigabebericht. Tore ohne Automatik (G3 Layout, G4 UI,
    G5 Inhalt, G8 Freigabe Bernd) werden nie als bestanden ausgegeben: G3 bis
    G5 bleiben offen, G8 ist offen oder gesperrt. Auf main (HEAD gleich
    origin/main) sind G2 und G7 mit Verweis auf den gemergten Pull Request
    nicht zutreffend; G8 bleibt dort immer gesperrt. Der Prozess steht in
    docs/FREIGABE.md.

Eingabe:
    -Projekt        Projektordner (Standard: Ordner über scripts/). Kann auf
                    einen anderen Worktree zeigen, z. B. für einen Probelauf
                    auf einem Release-Zweig. Das Skript ändert dort nichts.
    -Version        Version X.YY (Standard: Deckblatt von
                    source/fahrt-zum-kunden.html).
    -AusgabeOrdner  Ziel für die Berichte (Standard: <Projekt>/reports, in
                    .gitignore eingetragen).
    -AudioOrdner    Ordner mit den lokalen Podcast-MP3 (Standard:
                    <Projekt>/assets/audio).
    -Paket          Upload-Paket aus scripts/build-upload.ps1: das ZIP, oder
                    ein Ordner, neben dem das gleichnamige ZIP liegt (dann
                    wird dieses ZIP geprüft). Standard: das jüngste
                    <Projekt>/output/ftp/relingit-upload-v<Version>-*.zip.
                    Ein Paket ohne Audio (Name endet auf -ohne-audio oder
                    Manifest mit Zeile "Ohne Audio:") macht die MP3-Prüfung
                    in G6 nicht zutreffend. Ein ZIP wird mit
                    scripts/pruefe-paket.ps1 gegen UPLOAD-MANIFEST.txt geprüft
                    (G6); SHA-256 und Zahl der Einträge stehen im Bericht.
    -Standards      Übersicht der Standards-Familie (data/standards.yaml) aus der
                    lokalen Arbeitskopie. Standard: ../uebersicht neben dem
                    Projektordner. Fehlt sie, bleibt G1 offen, denn die CI kann
                    diese privaten Repositories nicht lesen (docs/ANHANG-PRUEFUNG.md).
    -OhnePester     Pester-Tests nicht ausführen (G1 dann offen).
    -OhneGh         Pull-Request-Stand nicht mit gh abfragen (Teile von G2
                    und G7 dann offen).

Ausgabe:
    <AusgabeOrdner>/FREIGABE-vX.YY.md  Tabelle Tor, Ergebnis, Nachweis und
                                       alle Einzelprüfungen; wird bei jedem
                                       Lauf neu geschrieben.
    <AusgabeOrdner>/SICHTUNG-vX.YY.md  Sichtungsliste für Bernd (Spalten
                                       Ergebnis Ja/Nein und Bemerkung). Wird
                                       nur angelegt, wenn sie fehlt; eine
                                       vorhandene Liste wird gelesen und
                                       ausgewertet, nie überschrieben.
    Exit-Code 1, wenn eine automatische Prüfung nicht bestanden ist, sonst 0.
    Exit-Code 0 bedeutet nicht Freigabe: G8 erteilt nur Bernd.
#>
param(
    [string]$Projekt = "",
    [string]$Version = "",
    [string]$AusgabeOrdner = "",
    [string]$AudioOrdner = "",
    [string]$Paket = "",
    [string]$Standards = "",
    [switch]$OhnePester,
    [switch]$OhneGh
)

$ErrorActionPreference = "Stop"
if (-not $Projekt) { $Projekt = Split-Path -Parent $PSScriptRoot }
$Projekt = (Resolve-Path -LiteralPath $Projekt).Path
if (-not $AusgabeOrdner) { $AusgabeOrdner = Join-Path $Projekt "reports" }
if (-not $AudioOrdner) { $AudioOrdner = Join-Path $Projekt "assets/audio" }
$pwshPfad = (Get-Process -Id $PID).Path

# Ergebniswerte laut docs/freigabe.yaml. Rangfolge für die Zusammenfassung je Tor.
# "nicht zutreffend" zählt nicht gegen das Tor (z. B. MP3-Prüfung bei einem Paket ohne Audio).
$rang = @{ "nicht zutreffend" = -1; "bestanden" = 0; "offen" = 1; "gesperrt" = 2; "nicht bestanden" = 3 }
$nichtBlockierend = @("bestanden", "nicht zutreffend")
$pruefungen = [System.Collections.Generic.List[object]]::new()
function Add-Pruefung([string]$Tor, [string]$Name, [string]$Ergebnis, [string]$Nachweis) {
    $pruefungen.Add([pscustomobject]@{ Tor = $Tor; Pruefung = $Name; Ergebnis = $Ergebnis; Nachweis = $Nachweis })
}

# Führt einen externen Befehl im Projektordner aus und liefert Exit-Code und Ausgabe.
function Invoke-Befehl([string]$Datei, [string[]]$Argumente) {
    $vorher = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    Push-Location -LiteralPath $Projekt
    try {
        $ausgabe = & $Datei @Argumente 2>&1 | ForEach-Object { "$_" }
        $code = $LASTEXITCODE
    } finally {
        Pop-Location
        $ErrorActionPreference = $vorher
    }
    return [pscustomobject]@{ ExitCode = $code; Ausgabe = @($ausgabe) }
}

# Tabellenzellen: keine Zeilenumbrüche, senkrechte Striche maskiert.
function Format-Zelle([string]$Text) {
    return (($Text -replace '\r?\n', ' ' -replace '\s{2,}', ' ') -replace '\|', '\|').Trim()
}

# --- Version ---------------------------------------------------------------
$quellHtml = Join-Path $Projekt "source/fahrt-zum-kunden.html"
if (-not $Version) {
    if (-not (Test-Path -LiteralPath $quellHtml)) { throw "Version nicht angegeben und $quellHtml fehlt." }
    $cover = [regex]::Match((Get-Content -Raw -LiteralPath $quellHtml), '<div\s+class="cover-meta">[\s\S]*?<span>\s*Version\s+(?<v>\d+\.\d+)\s*</span>')
    if (-not $cover.Success) { throw "Version im Deckblatt von source/fahrt-zum-kunden.html nicht lesbar. Bitte -Version angeben." }
    $Version = $cover.Groups['v'].Value
}
if ($Version -notmatch '^\d+\.\d+$') { throw "Version muss die Form X.YY haben: $Version" }

# --- G7 Git (zuerst, damit die eigenen Berichte den Status nicht beeinflussen) ---
$gitVorhanden = [bool](Get-Command git -ErrorAction SilentlyContinue)
$branch = ""
$commit = ""
$aufMain = $false
if (-not $gitVorhanden) {
    Add-Pruefung "G7" "git status sauber" "offen" "git nicht gefunden"
} else {
    $istRepo = Invoke-Befehl "git" @("rev-parse", "--is-inside-work-tree")
    if ($istRepo.ExitCode -ne 0) {
        Add-Pruefung "G7" "git status sauber" "nicht bestanden" "kein Git-Arbeitsverzeichnis: $Projekt"
    } else {
        $status = Invoke-Befehl "git" @("status", "--porcelain")
        if ($status.ExitCode -ne 0) {
            Add-Pruefung "G7" "git status sauber" "nicht bestanden" "git status fehlgeschlagen"
        } elseif ($status.Ausgabe.Count -gt 0) {
            $liste = ($status.Ausgabe | Select-Object -First 5) -join "; "
            Add-Pruefung "G7" "git status sauber" "nicht bestanden" "$($status.Ausgabe.Count) Änderung(en): $liste"
        } else {
            Add-Pruefung "G7" "git status sauber" "bestanden" "git status --porcelain ohne Ausgabe"
        }

        $commit = ((Invoke-Befehl "git" @("rev-parse", "--short", "HEAD")).Ausgabe | Select-Object -First 1)
        $branch = ((Invoke-Befehl "git" @("rev-parse", "--abbrev-ref", "HEAD")).Ausgabe | Select-Object -First 1)
        $losgeloest = $branch -eq "HEAD"
        if ($losgeloest) {
            # Losgelöster Stand (z. B. Probelauf-Worktree): Branch über den Remote-Zweig ermitteln.
            $remote = (Invoke-Befehl "git" @("branch", "-r", "--points-at", "HEAD", "--format=%(refname:short)")).Ausgabe |
                Where-Object { $_ -like "origin/*" -and $_ -ne "origin/HEAD" -and $_ -ne "origin" } | Select-Object -First 1
            $branch = if ($remote) { $remote -replace '^origin/', '' } else { "" }
        }
        if (-not $branch) {
            Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "nicht bestanden" "losgelöster Stand $commit ohne passenden Remote-Zweig"
        } elseif ($branch -eq "main") {
            # R68 (Befund F2 aus R61): Auf main sind G2 und G7 vom Aufbau her nicht
            # bestehbar. Ist HEAD gleich origin/main, wird das Ergebnis im gh-Abschnitt
            # mit Verweis auf den gemergten Pull Request als "nicht zutreffend" gewertet.
            $mainHead = (Invoke-Befehl "git" @("rev-parse", "HEAD")).Ausgabe | Select-Object -First 1
            $mainOrigin = Invoke-Befehl "git" @("rev-parse", "--verify", "--quiet", "refs/remotes/origin/main")
            if ($mainOrigin.ExitCode -ne 0) {
                Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "nicht bestanden" "Branch main, origin/main nicht vorhanden"
            } elseif (($mainOrigin.Ausgabe | Select-Object -First 1) -ne $mainHead) {
                Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "nicht bestanden" "Branch main, HEAD $commit weicht von origin/main ab"
            } else {
                $aufMain = $true
            }
        } else {
            $upstream = Invoke-Befehl "git" @("rev-parse", "--verify", "--quiet", "refs/remotes/origin/$branch")
            $head = (Invoke-Befehl "git" @("rev-parse", "HEAD")).Ausgabe | Select-Object -First 1
            $zusatz = if ($losgeloest) { " (losgelöster Stand)" } else { "" }
            $hinter = (Invoke-Befehl "git" @("rev-list", "--count", "HEAD..origin/main")).Ausgabe | Select-Object -First 1
            $hinterText = if ($hinter -match '^\d+$' -and [int]$hinter -gt 0) { "; Hinweis: $hinter Commit(s) hinter origin/main" } else { "" }
            if ($upstream.ExitCode -ne 0) {
                Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "nicht bestanden" "Branch $branch$zusatz ist nicht auf origin gepusht"
            } elseif (($upstream.Ausgabe | Select-Object -First 1) -ne $head) {
                Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "nicht bestanden" "Branch $branch${zusatz}: HEAD $commit weicht von origin/$branch ab$hinterText"
            } else {
                Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "bestanden" "Branch $branch$zusatz, HEAD $commit = origin/$branch$hinterText"
            }
        }
    }
}

# Pull-Request-Stand per gh (G7) und Review-Status (G2).
$ghVorhanden = [bool](Get-Command gh -ErrorAction SilentlyContinue)
if ($aufMain) {
    # Lauf auf main mit HEAD = origin/main: Verweis auf den gemergten Pull Request (R68).
    $mergedPr = $null
    $grund = if ($OhneGh) { "mit -OhneGh übersprungen" } elseif (-not $ghVorhanden) { "gh nicht gefunden" } else { "" }
    if (-not $grund) {
        $sha = (Invoke-Befehl "git" @("rev-parse", "HEAD")).Ausgabe | Select-Object -First 1
        $api = Invoke-Befehl "gh" @("api", "repos/{owner}/{repo}/commits/$sha/pulls")
        $liste = $null
        if ($api.ExitCode -eq 0) { try { $liste = @(($api.Ausgabe -join "`n") | ConvertFrom-Json) } catch { $liste = $null } }
        if ($null -eq $liste) {
            $grund = "gh-Abfrage fehlgeschlagen: $(($api.Ausgabe | Select-Object -First 1))"
        } else {
            $mergedPr = $liste | Where-Object { $_.merged_at -and $_.base.ref -eq "main" } | Select-Object -First 1
            if (-not $mergedPr) { $grund = "kein gemergter Pull Request gegen main zu HEAD $commit gefunden" }
        }
    }
    if (-not $mergedPr) {
        Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "offen" "Branch main, HEAD $commit = origin/main; Verweis auf den gemergten Pull Request fehlt ($grund)"
        Add-Pruefung "G7" "Pull Request offen, kein Draft, Checks grün" "offen" "Branch main; $grund"
        Add-Pruefung "G2" "Review ohne Änderungswunsch" "offen" "Branch main; $grund"
    } else {
        $mergedAm = if ($mergedPr.merged_at -is [datetime]) { $mergedPr.merged_at.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ") } else { "$($mergedPr.merged_at)" }
        $prText = "PR #$($mergedPr.number), gemergt $mergedAm ($($mergedPr.html_url))"
        Add-Pruefung "G7" "Feature-Branch, gleich Upstream" "nicht zutreffend" "Branch main, HEAD $commit = origin/main, gemergt mit $prText; die Prüfung gilt auf dem Feature-Branch vor dem Merge"
        Add-Pruefung "G7" "Pull Request offen, kein Draft, Checks grün" "nicht zutreffend" "Lauf auf main; $prText"
        $rv = Invoke-Befehl "gh" @("pr", "view", "$($mergedPr.number)", "--json", "reviewDecision")
        $entscheidung = ""
        if ($rv.ExitCode -eq 0) { try { $entscheidung = (($rv.Ausgabe -join "`n") | ConvertFrom-Json).reviewDecision } catch { $entscheidung = $null } } else { $entscheidung = $null }
        if ($null -eq $entscheidung) {
            Add-Pruefung "G2" "Review ohne Änderungswunsch" "offen" "Review-Status von PR #$($mergedPr.number) nicht abfragbar"
        } elseif ($entscheidung -eq "CHANGES_REQUESTED") {
            Add-Pruefung "G2" "Review ohne Änderungswunsch" "nicht bestanden" "gemergter PR #$($mergedPr.number): CHANGES_REQUESTED"
        } else {
            $review = if ($entscheidung) { $entscheidung } else { "kein Review-Status" }
            Add-Pruefung "G2" "Review ohne Änderungswunsch" "nicht zutreffend" "Lauf auf main; gemergter PR #$($mergedPr.number): $review"
        }
    }
} elseif ($OhneGh -or -not $ghVorhanden -or -not $branch -or $branch -eq "main") {
    $grund = if ($OhneGh) { "mit -OhneGh übersprungen" } elseif (-not $ghVorhanden) { "gh nicht gefunden" } else { "kein Feature-Branch" }
    Add-Pruefung "G7" "Pull Request offen, kein Draft, Checks grün" "offen" $grund
    Add-Pruefung "G2" "Review ohne Änderungswunsch" "offen" $grund
} else {
    $pr = Invoke-Befehl "gh" @("pr", "list", "--head", $branch, "--state", "open", "--json", "number,url,isDraft,baseRefName,reviewDecision,mergeable,statusCheckRollup")
    $daten = $null
    if ($pr.ExitCode -eq 0) { try { $daten = @(($pr.Ausgabe -join "`n") | ConvertFrom-Json) } catch { $daten = $null } }
    if ($null -eq $daten) {
        Add-Pruefung "G7" "Pull Request offen, kein Draft, Checks grün" "offen" "gh-Abfrage fehlgeschlagen: $(($pr.Ausgabe | Select-Object -First 1))"
        Add-Pruefung "G2" "Review ohne Änderungswunsch" "offen" "gh-Abfrage fehlgeschlagen"
    } elseif ($daten.Count -eq 0) {
        Add-Pruefung "G7" "Pull Request offen, kein Draft, Checks grün" "nicht bestanden" "kein offener Pull Request für $branch"
        Add-Pruefung "G2" "Review ohne Änderungswunsch" "offen" "kein offener Pull Request"
    } else {
        $p = $daten[0]
        $checks = @($p.statusCheckRollup)
        $fehler = @($checks | Where-Object { ($_.conclusion -and $_.conclusion -notin @("SUCCESS", "NEUTRAL", "SKIPPED")) -or $_.state -in @("FAILURE", "ERROR") })
        $laufend = @($checks | Where-Object { -not $_.conclusion -and $_.state -notin @("SUCCESS", "FAILURE", "ERROR") })
        $text = "PR #$($p.number) gegen $($p.baseRefName), Draft: $(if ($p.isDraft) { 'ja' } else { 'nein' }), mergeable: $($p.mergeable), Checks: $($checks.Count) gesamt, $($fehler.Count) fehlgeschlagen, $($laufend.Count) laufend ($($p.url))"
        $ergebnis = if ($p.baseRefName -ne "main" -or $p.isDraft -or $fehler.Count -gt 0 -or $p.mergeable -eq "CONFLICTING") { "nicht bestanden" }
            elseif ($checks.Count -eq 0 -or $laufend.Count -gt 0 -or $p.mergeable -ne "MERGEABLE") { "offen" }
            else { "bestanden" }
        Add-Pruefung "G7" "Pull Request offen, kein Draft, Checks grün" $ergebnis $text
        $review = if ($p.reviewDecision) { $p.reviewDecision } else { "kein Review-Status" }
        $reviewErgebnis = if ($p.reviewDecision -eq "CHANGES_REQUESTED") { "nicht bestanden" } else { "bestanden" }
        Add-Pruefung "G2" "Review ohne Änderungswunsch" $reviewErgebnis "PR #$($p.number): $review"
    }
}

# --- G1 Code ---------------------------------------------------------------
$ciCheck = Join-Path $Projekt "scripts/ci-check.ps1"
if (-not (Test-Path -LiteralPath $ciCheck)) {
    Add-Pruefung "G1" "ci-check.ps1" "nicht bestanden" "scripts/ci-check.ps1 fehlt"
} else {
    $ci = Invoke-Befehl $pwshPfad @("-NoProfile", "-NonInteractive", "-File", $ciCheck)
    if ($ci.ExitCode -eq 0) {
        $okZeile = $ci.Ausgabe | Where-Object { $_ -like "OK:*" } | Select-Object -Last 1
        Add-Pruefung "G1" "ci-check.ps1" "bestanden" "Exit 0; $okZeile"
    } else {
        $fehlerZeilen = ($ci.Ausgabe | Where-Object { $_ -and $_ -notlike "Hinweis:*" } | Select-Object -First 3) -join "; "
        Add-Pruefung "G1" "ci-check.ps1" "nicht bestanden" "Exit $($ci.ExitCode); $fehlerZeilen"
    }
}

# Faktenliste des Anhangs gegen die Standards-Familie. Den Rest des Anhangs prüft ci-check.ps1.
$anhangFakten = $null
$anhangFaktenPfad = Join-Path $Projekt "docs/anhang-fakten.json"
if (Test-Path -LiteralPath $anhangFaktenPfad) { $anhangFakten = Get-Content -Raw -Encoding utf8 -LiteralPath $anhangFaktenPfad | ConvertFrom-Json }
if (-not $Standards) { $Standards = Join-Path (Split-Path -Parent $Projekt) "uebersicht/data/standards.yaml" }
if (-not $anhangFakten) {
    Add-Pruefung "G1" "Standards im Anhang" "nicht bestanden" "docs/anhang-fakten.json fehlt"
} elseif (@($anhangFakten.standards.liste).Count -eq 0) {
    Add-Pruefung "G1" "Standards im Anhang" "nicht zutreffend" "Faktenliste nennt keine Standards"
} elseif (-not (Test-Path -LiteralPath $Standards -PathType Leaf)) {
    Add-Pruefung "G1" "Standards im Anhang" "offen" "Übersicht der Standards nicht gefunden: $Standards (Schalter -Standards)"
} else {
    . (Join-Path $PSScriptRoot "anhang-auswerten.ps1")
    $abweichung = @(Test-AnhangStandards (Get-Content -Raw -Encoding utf8 -LiteralPath $Standards) $anhangFakten | ForEach-Object Text)
    $quellStand = "unbekannt, keine Git-Arbeitskopie"
    if ($gitVorhanden) {
        $quellLog = Invoke-Befehl "git" @("-C", (Split-Path -Parent $Standards), "log", "-1", "--format=%h vom %cs")
        if ($quellLog.ExitCode -eq 0) { $quellStand = $quellLog.Ausgabe | Select-Object -First 1 }
    }
    if ($abweichung.Count -gt 0) {
        Add-Pruefung "G1" "Standards im Anhang" "nicht bestanden" ($abweichung -join "; ")
    } else {
        Add-Pruefung "G1" "Standards im Anhang" "bestanden" "$(@($anhangFakten.standards.liste).Count) Standards gleich der Übersicht (Stand $quellStand; vorher git pull)"
    }
}

$jsDateien = @(Get-ChildItem -LiteralPath (Join-Path $Projekt "assets/js") -Filter "*.js" -File -ErrorAction SilentlyContinue)
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Add-Pruefung "G1" "node --check" "offen" "node nicht gefunden"
} elseif ($jsDateien.Count -eq 0) {
    Add-Pruefung "G1" "node --check" "nicht bestanden" "keine Dateien unter assets/js"
} else {
    $nodeFehler = @()
    foreach ($js in $jsDateien) {
        if ((Invoke-Befehl "node" @("--check", $js.FullName)).ExitCode -ne 0) { $nodeFehler += $js.Name }
    }
    if ($nodeFehler.Count -gt 0) {
        Add-Pruefung "G1" "node --check" "nicht bestanden" "Syntaxfehler in: $($nodeFehler -join ', ')"
    } else {
        Add-Pruefung "G1" "node --check" "bestanden" "$($jsDateien.Count) Dateien ohne Fehler: $(($jsDateien | ForEach-Object Name) -join ', ')"
    }
}

$testOrdner = Join-Path $Projekt "tests"
if ($OhnePester) {
    Add-Pruefung "G1" "Pester-Tests" "offen" "mit -OhnePester übersprungen"
} elseif (-not (Test-Path -LiteralPath $testOrdner)) {
    Add-Pruefung "G1" "Pester-Tests" "offen" "kein Ordner tests/"
} else {
    $pesterBefehl = "`$r = Invoke-Pester -Path '$($testOrdner -replace "'", "''")' -PassThru; " +
        "Write-Output ('PESTER-ERGEBNIS ' + `$r.PassedCount + ' ' + `$r.FailedCount); exit [int](`$r.FailedCount -gt 0)"
    $pester = Invoke-Befehl $pwshPfad @("-NoProfile", "-NonInteractive", "-Command", $pesterBefehl)
    $zeile = $pester.Ausgabe | Where-Object { $_ -match '^PESTER-ERGEBNIS (\d+) (\d+)$' } | Select-Object -Last 1
    if ($zeile -match '^PESTER-ERGEBNIS (?<ok>\d+) (?<fehler>\d+)$') {
        $ergebnis = if ($pester.ExitCode -eq 0 -and [int]$Matches.fehler -eq 0) { "bestanden" } else { "nicht bestanden" }
        Add-Pruefung "G1" "Pester-Tests" $ergebnis "Invoke-Pester -Path tests: $($Matches.ok) bestanden, $($Matches.fehler) fehlgeschlagen"
    } else {
        Add-Pruefung "G1" "Pester-Tests" "nicht bestanden" "Invoke-Pester ohne Ergebnis, Exit $($pester.ExitCode): $(($pester.Ausgabe | Select-Object -Last 1))"
    }
}

# --- G2 Kommentare: jedes Skript erklärt sich in den ersten zehn Zeilen. ----
$skripte = @(Get-ChildItem -LiteralPath (Join-Path $Projekt "scripts") -Recurse -File -Include "*.ps1", "*.py" -ErrorAction SilentlyContinue)
$ohneKommentar = @()
foreach ($skript in $skripte) {
    $kopf = @(Get-Content -LiteralPath $skript.FullName -TotalCount 10)
    if (-not ($kopf | Where-Object { $_ -match '^\s*(#|<#|""")' })) {
        $ohneKommentar += $skript.FullName.Substring($Projekt.Length + 1)
    }
}
if ($skripte.Count -eq 0) {
    Add-Pruefung "G2" "Kopfkommentar je Skript" "offen" "keine Skripte unter scripts/"
} elseif ($ohneKommentar.Count -gt 0) {
    Add-Pruefung "G2" "Kopfkommentar je Skript" "nicht bestanden" "ohne Kommentar in den ersten zehn Zeilen: $($ohneKommentar -join ', ')"
} else {
    Add-Pruefung "G2" "Kopfkommentar je Skript" "bestanden" "$($skripte.Count) Skripte unter scripts/ mit Kommentar in den ersten zehn Zeilen"
}

# --- G6 Lokal ----------------------------------------------------------------
# Upload-Paket ermitteln: -Paket oder das jüngste Paket dieser Version unter output/ftp.
$paketPfad = ""
if ($Paket) {
    if (-not (Test-Path -LiteralPath $Paket)) { throw "Paket nicht gefunden: $Paket" }
    $paketPfad = (Resolve-Path -LiteralPath $Paket).Path
} else {
    $kandidat = Get-ChildItem -LiteralPath (Join-Path $Projekt "output/ftp") -Filter "relingit-upload-v$Version-*.zip" -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($kandidat) { $paketPfad = $kandidat.FullName }
}
# Nacharbeit S2 zu R68 (Entscheidung Product Owner 27.11.2026): Wird ein Ordner
# übergeben, gilt das gleichnamige ZIP daneben als Paket. Fehlt es, bleibt die
# Manifestprüfung offen.
$paketOrdnerHinweis = ""
if ($paketPfad -and (Test-Path -LiteralPath $paketPfad -PathType Container)) {
    $paketPfad = $paketPfad.TrimEnd('\', '/')
    if (Test-Path -LiteralPath "$paketPfad.zip" -PathType Leaf) {
        $paketOrdnerHinweis = "; geprüft wurde das ZIP neben dem übergebenen Ordner"
        $paketPfad = "$paketPfad.zip"
    }
}
$paketName = if ($paketPfad) { Split-Path -Leaf $paketPfad } else { "" }
$paketOhneAudio = $false
$paketArbeitsfassung = $false
$paketPdfUngeprueft = $false
$paketMp3 = @()
if ($paketPfad) {
    # Inhalt lesen: Dateiliste und UPLOAD-MANIFEST.txt, aus ZIP oder Ordner.
    $manifest = ""
    if (Test-Path -LiteralPath $paketPfad -PathType Container) {
        $paketDateien = @(Get-ChildItem -LiteralPath $paketPfad -Recurse -File | ForEach-Object { $_.FullName.Substring($paketPfad.Length + 1).Replace('\', '/') })
        $manifestPfad = Join-Path $paketPfad "UPLOAD-MANIFEST.txt"
        if (Test-Path -LiteralPath $manifestPfad) { $manifest = Get-Content -Raw -Encoding utf8 -LiteralPath $manifestPfad }
    } else {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archiv = [System.IO.Compression.ZipFile]::OpenRead($paketPfad)
        try {
            $paketDateien = @($archiv.Entries | Where-Object { -not $_.FullName.EndsWith('/') } | ForEach-Object { $_.FullName.Replace('\', '/') })
            $eintrag = $archiv.Entries | Where-Object { $_.FullName -eq "UPLOAD-MANIFEST.txt" } | Select-Object -First 1
            if ($eintrag) {
                $leser = New-Object System.IO.StreamReader($eintrag.Open(), [System.Text.Encoding]::UTF8)
                try { $manifest = $leser.ReadToEnd() } finally { $leser.Dispose() }
            }
        } finally {
            $archiv.Dispose()
        }
    }
    $paketMp3 = @($paketDateien | Where-Object { $_ -like "assets/audio/*.mp3" })
    $paketOhneAudio = ($paketName -match '-ohne-audio(\.zip)?$') -or ($manifest -match '(?m)^Ohne Audio:')
    # Probepaket aus build-upload.ps1 -ArbeitsfassungErlaubt: nie freigeben.
    $paketArbeitsfassung = ($paketName -match '-arbeitsfassung(-|\.zip$|$)') -or ($manifest -match '(?m)^Arbeitsfassung:')
    # build-upload.ps1 konnte das Deckblatt der PDF nicht lesen.
    $paketPdfUngeprueft = $manifest -match '(?m)^PDF-Deckblatt:'
}

# Upload-Paket gegen UPLOAD-MANIFEST.txt (R68): scripts/pruefe-paket.ps1 liest das ZIP
# nur lesend; in den Bericht gehen SHA-256 des ZIP und die Zahl der Einträge.
# Ein Baum-Vergleich mit einem Commit ist nicht Teil dieser Prüfung (eigener Folgeauftrag).
$paketPruefer = Join-Path $PSScriptRoot "pruefe-paket.ps1"
$paketKennung = ""
if (-not $paketPfad) {
    Add-Pruefung "G6" "Upload-Paket gegen Manifest" "offen" "kein Upload-Paket gefunden (output/ftp/relingit-upload-v$Version-*.zip oder -Paket)"
} elseif (Test-Path -LiteralPath $paketPfad -PathType Container) {
    Add-Pruefung "G6" "Upload-Paket gegen Manifest" "offen" "Paket $paketName ist ein Ordner; $paketName.zip daneben fehlt (scripts/pruefe-paket.ps1 prüft nur das ZIP)"
} elseif (-not (Test-Path -LiteralPath $paketPruefer)) {
    Add-Pruefung "G6" "Upload-Paket gegen Manifest" "nicht bestanden" "scripts/pruefe-paket.ps1 fehlt"
} else {
    $pp = Invoke-Befehl $pwshPfad @("-NoProfile", "-NonInteractive", "-File", $paketPruefer, "-Zip", $paketPfad)
    $hashZeile = $pp.Ausgabe | Where-Object { $_ -match '^\| SHA-256 \| `(?<h>[0-9A-Fa-f]{64})` \|' } | Select-Object -First 1
    $zipHash = if ($hashZeile -match '`(?<h>[0-9A-Fa-f]{64})`') { $Matches.h } else { "unbekannt" }
    $eintragZeile = $pp.Ausgabe | Where-Object { $_ -match '^\| Einträge \| \d+' } | Select-Object -First 1
    $eintraegeZahl = if ($eintragZeile -match '^\| Einträge \| (?<n>\d+)') { $Matches.n } else { "unbekannt" }
    $paketKennung = "$paketName, SHA-256 $zipHash, $eintraegeZahl Einträge"
    if ($paketArbeitsfassung) {
        Add-Pruefung "G6" "Upload-Paket gegen Manifest" "nicht bestanden" "${paketKennung}; Probepaket einer Arbeitsfassung, nicht hochladen$paketOrdnerHinweis"
    } elseif ($pp.ExitCode -eq 0 -and $paketPdfUngeprueft) {
        Add-Pruefung "G6" "Upload-Paket gegen Manifest" "offen" "${paketKennung}; Deckblatt der PDF beim Bauen nicht lesbar, Vermerk 'Arbeitsfassung' ungeprüft; mit pdftotext neu bauen$paketOrdnerHinweis"
    } elseif ($pp.ExitCode -eq 0) {
        Add-Pruefung "G6" "Upload-Paket gegen Manifest" "bestanden" "${paketKennung}; jede Datei gleich UPLOAD-MANIFEST.txt (pruefe-paket.ps1 Exit 0)$paketOrdnerHinweis"
    } else {
        $meldungen = ($pp.Ausgabe | Where-Object { $_ -match '^\s+- |^Abbruch' } | Select-Object -First 3) -join "; "
        Add-Pruefung "G6" "Upload-Paket gegen Manifest" "nicht bestanden" "${paketKennung}; pruefe-paket.ps1 Exit $($pp.ExitCode): $meldungen$paketOrdnerHinweis"
    }
}

# Podcast-Folgen und Prüfsummen: gelesen für G6 und für die Punkte je Folge in der Sichtungsliste.
$summenDatei = Join-Path $Projekt "assets/audio/SHA256SUMS.txt"
$erwartet = [ordered]@{}
if (Test-Path -LiteralPath $summenDatei) {
    foreach ($zeile in (Get-Content -LiteralPath $summenDatei -Encoding utf8)) {
        $m = [regex]::Match($zeile, '^(?<hash>[0-9a-fA-F]{64}) [ *](?<name>\S+)$')
        if ($m.Success) { $erwartet[$m.Groups['name'].Value] = $m.Groups['hash'].Value.ToUpperInvariant() }
    }
}
if ($paketOhneAudio -and $paketMp3.Count -gt 0) {
    Add-Pruefung "G6" "Podcast-MP3 gegen SHA256SUMS.txt" "nicht bestanden" "Paket $paketName ist als ohne Audio gekennzeichnet, enthält aber $($paketMp3.Count) MP3: $($paketMp3 -join ', ')"
} elseif ($paketOhneAudio) {
    # Entscheidung Bernd, 10.11.2026 (Auftrag R54): Bei einem Paket ohne Audio gilt die MP3-Prüfung nicht.
    Add-Pruefung "G6" "Podcast-MP3 gegen SHA256SUMS.txt" "nicht zutreffend" "Paket $paketName enthält keine Podcast-MP3 (ohne Audio); die Live-MP3 bleiben beim Upload unverändert, darum entfällt der Prüfsummenvergleich"
} elseif (-not (Test-Path -LiteralPath $summenDatei)) {
    Add-Pruefung "G6" "Podcast-MP3 gegen SHA256SUMS.txt" "nicht bestanden" "assets/audio/SHA256SUMS.txt fehlt"
} else {
    $fehlend = @(); $abweichend = @(); $passend = @()
    foreach ($name in $erwartet.Keys) {
        $pfad = Join-Path $AudioOrdner $name
        if (-not (Test-Path -LiteralPath $pfad -PathType Leaf)) { $fehlend += $name; continue }
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $pfad).Hash -eq $erwartet[$name]) { $passend += $name } else { $abweichend += $name }
    }
    $text = "$($passend.Count) von $($erwartet.Count) passend"
    $text = if ($paketName) { "Paket ${paketName} mit Audio; $text" } else { "kein Upload-Paket gefunden; $text" }
    if ($abweichend.Count -gt 0) { $text += "; abweichend: $($abweichend -join ', ')" }
    if ($fehlend.Count -gt 0) { $text += "; nicht vorhanden in ${AudioOrdner}: $($fehlend -join ', ')" }
    $ergebnis = if ($erwartet.Count -eq 0 -or $abweichend.Count -gt 0) { "nicht bestanden" } elseif ($fehlend.Count -gt 0) { "offen" } else { "bestanden" }
    Add-Pruefung "G6" "Podcast-MP3 gegen SHA256SUMS.txt" $ergebnis $text
}

$vorschau = Join-Path $PSScriptRoot "vorschau.ps1"
$python = Get-Command python, python3 -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not (Test-Path -LiteralPath $vorschau)) {
    Add-Pruefung "G6" "Lokale Vorschau möglich" "nicht bestanden" "scripts/vorschau.ps1 fehlt"
} elseif (-not $python) {
    Add-Pruefung "G6" "Lokale Vorschau möglich" "offen" "Python nicht gefunden (für python -m http.server)"
} else {
    Add-Pruefung "G6" "Lokale Vorschau möglich" "bestanden" "scripts/vorschau.ps1 vorhanden, Python: $($python.Source)"
}

# --- Sichtungsliste (Nachweis für G3, G4, G5) ---------------------------------
New-Item -ItemType Directory -Path $AusgabeOrdner -Force | Out-Null
$sichtungPfad = Join-Path $AusgabeOrdner "SICHTUNG-v$Version.md"
$freigabePfad = Join-Path $AusgabeOrdner "FREIGABE-v$Version.md"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$jetzt = (Get-Date).ToString("yyyy-MM-dd HH:mm")

$seitenzahl = "?"
$appJs = Join-Path $Projekt "assets/js/app.js"
if (Test-Path -LiteralPath $appJs) {
    $m = [regex]::Match((Get-Content -Raw -LiteralPath $appJs), 'fallbackRelease\s*=\s*\{[\s\S]*?pageCount:\s*(?<n>\d+)')
    if ($m.Success) { $seitenzahl = $m.Groups['n'].Value }
}

if (-not (Test-Path -LiteralPath $sichtungPfad)) {
    $seiten = @(
        @("Startseite", "index.html: Kopf, Version, Datum und Seitenzahl, Navigation, kein waagrechter Bildlauf"),
        @("Lesefassung", "lesen.html: Geschichte lädt, Inhaltsverzeichnis springt zu den Kapiteln"),
        # Download-Link liegt seit v1.38 auf der Startseite und auf handout-pdf.html, nicht auf handout.html (R78, Entscheidung Product Owner 24.11.2026).
        @("Handout", "handout.html: Handout lädt; Download-Link auf index.html (Abschnitt Handout) und handout-pdf.html vorhanden"),
        @("Datenschutz", "datenschutz.html: vollständig lesbar, nichts abgeschnitten"),
        @("Impressum", "impressum.html: vollständig lesbar, nichts abgeschnitten"),
        @("Podcast-Player", "index.html, Abschnitt Podcast: Player und Cover sichtbar, Quellenangabe Google Gemini Notebook (früher NotebookLM) (ohne lokale MP3 nur Darstellung)")
    )
    # Weitere Bereiche stehen hinter den festen Seiten, damit W01 bis W18 ihre Nummern behalten.
    # Fehlt ein Bereich im Projekt, entfällt sein Punkt. Das dritte Feld nennt abweichende Breiten.
    $indexHtml = Join-Path $Projekt "index.html"
    if ((Test-Path -LiteralPath $indexHtml -PathType Leaf) -and (Get-Content -Raw -Encoding utf8 -LiteralPath $indexHtml) -match '<section\b[^>]*\sid="trailer"') {
        $seiten += , @("Trailer", "index.html, Abschnitt Trailer: Poster sichtbar, startet erst nach Klick, Bild und Musik laufen bis zum Ende")
    }
    foreach ($statisch in @(
        @("Buch-Seite", "buch.html"),
        @("Über-Seite", "ueber.html"),
        @("Geschichten-Übersicht", "geschichten/index.html"),
        @("Werkstatt", "werkstatt.html"),
        @("Systemlandschaft", "systemlandschaft.html"),
        @("Ringbuch", "ringbuch/index.html")
    )) {
        if (Test-Path -LiteralPath (Join-Path $Projekt $statisch[1]) -PathType Leaf) {
            $seiten += , @($statisch[0], "$($statisch[1]): vollständig lesbar, Links führen ans Ziel")
        }
    }
    $einzelseiten = @(Get-ChildItem -LiteralPath (Join-Path $Projekt "geschichten") -Filter "*.html" -File -ErrorAction SilentlyContinue | Where-Object Name -ne "index.html")
    if ($einzelseiten.Count -ge 1) {
        $seiten += , @("Einzelseite 1", "eine Seite unter geschichten/ (Dateiname in die Bemerkung): vollständig lesbar, Links führen ans Ziel")
    }
    if ($einzelseiten.Count -ge 2) {
        $seiten += , @("Einzelseite 2", "eine andere Seite unter geschichten/ als bei Einzelseite 1 (Dateiname in die Bemerkung): vollständig lesbar, Links führen ans Ziel", @(1280))
    }
    foreach ($folge in $erwartet.Keys) {
        $seiten += , @("Podcast-Folge", "index.html, Abschnitt Podcast, ${folge}: spielt im Player ab, Download-Link lädt diese MP3, Quellenangabe sichtbar", @(1280))
    }
    $pdf = @(
        @("Deckblatt", "Version $Version, Datum und Hinweis Neu in v$Version stimmen"),
        @("Neue Szene", "beginnt sauber, Überschrift vorhanden, kein abgeschnittener Text"),
        @("Codebox", "vollständig, nicht über den Seitenrand, gut lesbar"),
        @("SVG-Seite", "Grafik vollständig und scharf"),
        @("Mini-TOC", "alle Einträge vorhanden, Links springen an die richtige Stelle"),
        @("Seitenzahl", "Seitenzahl der PDF entspricht der Angabe auf der Startseite ($seitenzahl)")
    )
    $inhalt = @(
        @("Neue Szene gelesen", "neue Szene vollständig gelesen, keine inhaltlichen oder sprachlichen Fehler"),
        @("Versionshinweise", "Versionshistorie und Neu in v$Version beschreiben die Änderungen zutreffend")
    )
    foreach ($folge in $erwartet.Keys) {
        $inhalt += , @("Podcast-Folge", "$folge (SHA-256 $($erwartet[$folge].Substring(0, 8).ToLowerInvariant())…) ganz angehört; unveränderte Folge (gleiche SHA-256): frühere Sichtung genügt, Version in die Bemerkung")
    }
    # Was am Anhang Urteil braucht, steht als "urteil" in docs/anhang-fakten.json.
    foreach ($punkt in @($anhangFakten.urteil | Where-Object { $_ })) { $inhalt += , @($punkt.titel, $punkt.pruefpunkt) }
    $zeilen = [System.Collections.Generic.List[string]]::new()
    $zeilen.Add("# Sichtungsliste v$Version")
    $zeilen.Add("")
    $zeilen.Add("Erzeugt: $jetzt von scripts/freigabe-pruefen.ps1. Branch: $(if ($branch) { $branch } else { 'unbekannt' }), Commit: $(if ($commit) { $commit } else { 'unbekannt' }).")
    $zeilen.Add("")
    $zeilen.Add("Ablauf: Vorschau mit ``./scripts/vorschau.ps1`` starten (nur 127.0.0.1, Beenden mit Strg+C). Breite im Browser über die Entwicklerwerkzeuge einstellen (Strg+Umschalt+I, dann Strg+Umschalt+M). Die PDF liegt unter ``story/current/geschichte.pdf`` (``./scripts/vorschau.ps1 -Pdf``).")
    $zeilen.Add("")
    $zeilen.Add("In der Spalte Ergebnis genau **Ja** oder **Nein** eintragen, bei Nein eine Bemerkung. Diese Liste ist der Nachweis für G3 Layout, G4 UI und G5 Inhalt (docs/FREIGABE.md). Solange ein Punkt Nein oder leer ist, bleibt G8 gesperrt. Das Skript überschreibt diese Datei nicht.")
    $zeilen.Add("")
    $zeilen.Add("## Webseiten (G4 UI)")
    $zeilen.Add("")
    $zeilen.Add("| Nr | Tor | Bereich | Prüfpunkt | Breite | Ergebnis (Ja/Nein) | Bemerkung |")
    $zeilen.Add("|---|---|---|---|---|---|---|")
    $nr = 0
    foreach ($seite in $seiten) {
        $breiten = if ($seite.Count -gt 2) { $seite[2] } else { @(390, 768, 1280) }
        foreach ($breite in $breiten) {
            $nr++
            $zeilen.Add(("| W{0:D2} | G4 | {1} | {2} | {3} px |  |  |" -f $nr, $seite[0], $seite[1], $breite))
        }
    }
    $zeilen.Add("")
    $zeilen.Add("## PDF (G3 Layout)")
    $zeilen.Add("")
    $zeilen.Add("| Nr | Tor | Bereich | Prüfpunkt | Breite | Ergebnis (Ja/Nein) | Bemerkung |")
    $zeilen.Add("|---|---|---|---|---|---|---|")
    $nr = 0
    foreach ($punkt in $pdf) {
        $nr++
        $zeilen.Add(("| P{0:D2} | G3 | PDF: {1} | {2} | - |  |  |" -f $nr, $punkt[0], $punkt[1]))
    }
    $zeilen.Add("")
    $zeilen.Add("## Inhalt (G5 Inhalt)")
    $zeilen.Add("")
    $zeilen.Add("| Nr | Tor | Bereich | Prüfpunkt | Breite | Ergebnis (Ja/Nein) | Bemerkung |")
    $zeilen.Add("|---|---|---|---|---|---|---|")
    $nr = 0
    foreach ($punkt in $inhalt) {
        $nr++
        $zeilen.Add(("| I{0:D2} | G5 | {1} | {2} | - |  |  |" -f $nr, $punkt[0], $punkt[1]))
    }
    [System.IO.File]::WriteAllText($sichtungPfad, (($zeilen -join "`n") + "`n"), $utf8)
    $sichtungNeu = $true
} else {
    $sichtungNeu = $false
}

# Auswertung der Sichtungsliste (R78, Nacharbeit S1): Regeln und Funktion stehen in
# scripts/sichtung-auswerten.ps1.
. (Join-Path $PSScriptRoot "sichtung-auswerten.ps1")
$auswertung = Get-SichtungAuswertung @(Get-Content -LiteralPath $sichtungPfad -Encoding utf8)
$sichtung = $auswertung.Tore
$torUnbekannt = $auswertung.TorUnbekannt
$sichtungName = Split-Path -Leaf $sichtungPfad
$torNamen = @{ G3 = "Sichtung PDF"; G4 = "Sichtung Webseiten in 390, 768 und 1280 px"; G5 = "Inhalt gelesen" }
foreach ($tor in @("G3", "G4", "G5")) {
    $s = $sichtung[$tor]
    $summe = $s.Ja + $s.Nein + $s.Leer + $s.Unlesbar
    $text = "${sichtungName}: $($s.Ja) Ja, $($s.Nein) Nein, $($s.Leer) leer von $summe"
    if ($s.Unlesbar -gt 0) { $text = "${sichtungName}: $($s.Ja) Ja, $($s.Nein) Nein, $($s.Leer) leer, $($s.Unlesbar) unlesbar von $summe" }
    if ($s.Nein -gt 0) { $text += " (Nein: $($s.NeinNr -join ', '))" }
    if ($s.Unlesbar -gt 0) { $text += " (unlesbar, Ergebnis-Spalte nicht gefunden: $($s.UnlesbarNr -join ', '))" }
    if ($summe -eq 0) { $text = "${sichtungName}: keine Prüfpunkte für $tor gefunden" }
    elseif ($s.Ja -eq $summe -and $torUnbekannt.Count -eq 0) { $text += "; vollständig, Bestätigung durch Bernd mit G8" }
    # Nie bestanden: Die Sichtung ist ein menschlicher Nachweis, keine Automatik.
    Add-Pruefung $tor $torNamen[$tor] "offen" $text
}

# --- G8 Freigabe Bernd: nie automatisch, gesperrt solange etwas fehlt. -----------
$sperrgruende = @()
foreach ($tor in @("G1", "G2", "G6", "G7")) {
    $schlecht = @($pruefungen | Where-Object { $_.Tor -eq $tor -and $_.Ergebnis -notin $nichtBlockierend })
    if ($schlecht.Count -gt 0) { $sperrgruende += "$tor $(($schlecht | ForEach-Object Ergebnis | Sort-Object { $rang[$_] } -Descending | Select-Object -First 1))" }
}
foreach ($tor in @("G3", "G4", "G5")) {
    $s = $sichtung[$tor]
    if ($s.Nein -gt 0 -or $s.Leer -gt 0 -or $s.Unlesbar -gt 0 -or ($s.Ja + $s.Nein + $s.Leer + $s.Unlesbar) -eq 0) {
        $unlesbarText = if ($s.Unlesbar -gt 0) { ", $($s.Unlesbar) unlesbar" } else { "" }
        $sperrgruende += "$tor Sichtung unvollständig ($($s.Nein) Nein, $($s.Leer) leer$unlesbarText)"
    }
}
# Auch eine von Hand vorbereitete Sichtungsliste muss die Punkte zum Anhang enthalten.
$sichtungText = Get-Content -Raw -Encoding utf8 -LiteralPath $sichtungPfad
$anhangFehlt = @($anhangFakten.urteil | Where-Object { $_ -and $sichtungText -notmatch "(?m)^\|?.*\|\s*G5\s*\|.*$([regex]::Escape($_.titel))" } | ForEach-Object titel)
if ($anhangFehlt.Count -gt 0) { $sperrgruende += "Sichtungsliste ohne Punkt (Tor G5): $($anhangFehlt -join ', ')" }
if ($torUnbekannt.Count -gt 0) { $sperrgruende += "Sichtungsliste: Tor nicht erkannt bei $($torUnbekannt -join ', ')" }
# R68: "nicht zutreffend" für G2 und G7 auf main öffnet G8 nie. Freigegeben wird
# auf dem Feature-Branch vor dem Merge; ein Lauf auf main ist nur ein Nachweis.
if ($aufMain -or $branch -eq "main") {
    $sperrgruende += "Lauf auf main: G8 wird auf dem Feature-Branch vor dem Merge erteilt, nicht auf main"
}
if ($sperrgruende.Count -gt 0) {
    Add-Pruefung "G8" "Freigabe durch Bernd" "gesperrt" "Voraussetzungen fehlen: $($sperrgruende -join '; ')"
} else {
    Add-Pruefung "G8" "Freigabe durch Bernd" "offen" "Voraussetzungen erfüllt; Freigabe nur durch Bernd, z. B. PR-Kommentar 'Freigabe G8 v${Version}: ja'"
}

# --- Bericht -------------------------------------------------------------------
$tore = [ordered]@{ G1 = "Code"; G2 = "Kommentare"; G3 = "Layout"; G4 = "UI"; G5 = "Inhalt"; G6 = "Lokal"; G7 = "Git"; G8 = "Freigabe Bernd" }
$zusammenfassung = foreach ($tor in $tore.Keys) {
    $eintraege = @($pruefungen | Where-Object Tor -eq $tor)
    $schlechtestes = $eintraege | ForEach-Object Ergebnis | Sort-Object { $rang[$_] } -Descending | Select-Object -First 1
    [pscustomobject]@{
        Tor = $tor; Name = $tore[$tor]; Ergebnis = $schlechtestes
        Nachweis = ($eintraege | ForEach-Object { "$($_.Pruefung): $($_.Ergebnis)" }) -join "; "
    }
}
$nichtBestanden = @($pruefungen | Where-Object Ergebnis -eq "nicht bestanden")

$bericht = [System.Collections.Generic.List[string]]::new()
$bericht.Add("# Freigabebericht v$Version")
$bericht.Add("")
$bericht.Add("Erzeugt: $jetzt von scripts/freigabe-pruefen.ps1. Branch: $(if ($branch) { $branch } else { 'unbekannt' }), Commit: $(if ($commit) { $commit } else { 'unbekannt' }). Projekt: ``$Projekt``.")
$bericht.Add("")
$bericht.Add("Regel (docs/FREIGABE.md): Kein Merge, kein Tag und kein Upload, solange ein Tor nicht bestanden, offen oder gesperrt ist. G3, G4, G5 und G8 gibt das Skript nie als bestanden aus; G8 erteilt nur Bernd.")
$bericht.Add("")
$bericht.Add("## Tore")
$bericht.Add("")
$bericht.Add("| Tor | Name | Ergebnis | Nachweis |")
$bericht.Add("|---|---|---|---|")
foreach ($z in $zusammenfassung) {
    $bericht.Add("| $($z.Tor) | $($z.Name) | $($z.Ergebnis) | $(Format-Zelle $z.Nachweis) |")
}
$bericht.Add("")
$bericht.Add("## Einzelprüfungen")
$bericht.Add("")
$bericht.Add("| Tor | Prüfung | Ergebnis | Nachweis |")
$bericht.Add("|---|---|---|---|")
foreach ($p in ($pruefungen | Sort-Object Tor)) {
    $bericht.Add("| $($p.Tor) | $(Format-Zelle $p.Pruefung) | $($p.Ergebnis) | $(Format-Zelle $p.Nachweis) |")
}
$bericht.Add("")
$bericht.Add("## Gesamtergebnis")
$bericht.Add("")
$sichtungHinweis = if ($sichtungNeu) { "neu angelegt" } else { "vorhanden, ausgewertet, nicht überschrieben" }
if ($nichtBestanden.Count -gt 0) {
    $bericht.Add("Nicht freigabefähig: $($nichtBestanden.Count) automatische Prüfung(en) nicht bestanden.")
} else {
    $bericht.Add("Keine automatische Prüfung nicht bestanden. Freigabe erst nach Sichtung und Entscheidung von Bernd (G8).")
}
$bericht.Add("")
$bericht.Add("Sichtungsliste: ``$sichtungName`` ($sichtungHinweis).")
$bericht.Add("")
$bericht.Add("Upload-Paket: $(if ($paketKennung) { $paketKennung } elseif ($paketName) { "$paketName (nicht mit pruefe-paket.ps1 geprüft)" } else { 'keines gefunden' }).")
[System.IO.File]::WriteAllText($freigabePfad, (($bericht -join "`n") + "`n"), $utf8)

foreach ($z in $zusammenfassung) { Write-Host ("{0} {1,-15} {2}" -f $z.Tor, $z.Name, $z.Ergebnis) }
Write-Host "Bericht: $freigabePfad"
Write-Host "Sichtungsliste: $sichtungPfad ($sichtungHinweis)"
if ($nichtBestanden.Count -gt 0) {
    Write-Host "Ergebnis: $($nichtBestanden.Count) automatische Prüfung(en) nicht bestanden."
    exit 1
}
Write-Host "Ergebnis: keine automatische Prüfung nicht bestanden. G8 erteilt nur Bernd."
exit 0
