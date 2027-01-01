# Funktionen für die Prüfung des Anhangs gegen die Faktenliste docs/anhang-fakten.json.
# Wird per Dot-Sourcing von ci-check.ps1, freigabe-pruefen.ps1 und anhang-pruefen.ps1
# geladen und führt selbst nichts aus. Beschreibung: docs/ANHANG-PRUEFUNG.md.
#
# Jeder Befund hat einen Schlüssel (pruefung), einen Ort (Datei) und einen Text. Steht der
# Schlüssel in der Faktenliste unter bekannte_abweichungen, ist er bis zur Version in
# offen_bis nur ein Hinweis; ab dieser Version ist er ein Fehler.

$script:Zahlwoerter = @("null", "ein", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf", "zwölf", "dreizehn", "vierzehn", "fünfzehn")
$script:ZahlMuster = '(?<![\p{L}\d.,-])(?<zahl>zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|dreizehn|vierzehn|fünfzehn|\d{1,2})'

function Get-ZahlWert([string]$Wort) {
    if ($Wort -match '^\d+$') { return [int]$Wort }
    return [array]::IndexOf($script:Zahlwoerter, $Wort.ToLowerInvariant())
}

# Die Versionshistorie beschreibt frühere Stände ("neun Standards") und wird nie geprüft.
function Remove-Versionshistorie([string]$Html) {
    return [regex]::Replace($Html, '<section\s[^>]*id="kap-versionen"[^>]*>[\s\S]*?</section>', ' ')
}

# Liefert den sichtbaren Text als Sätze, dazu alt, aria-label, title und content (Meta-Angaben).
# Blockelemente trennen Sätze, Auszeichnungen im Satz (b, i, a) nicht. Reiner Text (llms.txt)
# wird an Zeilenenden getrennt.
function Get-AnhangSaetze([string]$Html) {
    $trenner = [string][char]1
    $text = [regex]::Replace($Html, 'data:[a-z]+/[^"''\s)]+', '')
    $attribute = @()
    if ($text -match '</[a-z]') {
        $text = [regex]::Replace($text, '<!--[\s\S]*?-->|<(script|style)\b[\s\S]*?</\1>', ' ')
        $attribute = @([regex]::Matches($text, '\s(?:alt|aria-label|title|content)="(?<wert>[^"]+)"') | ForEach-Object { $_.Groups['wert'].Value })
        $text = [regex]::Replace($text, '</?(?:b|i|em|strong|a|span|code|small|sup|sub|abbr)\b[^>]*>', '')
        $text = [regex]::Replace($text, '<[^>]+>', $trenner)
    } else {
        $text = [regex]::Replace($text, '\r?\n', $trenner)
    }
    $text = [System.Net.WebUtility]::HtmlDecode((@($text) + $attribute) -join $trenner)
    return @([regex]::Split($text, "$trenner|(?<=[.!?])\s+") | ForEach-Object { ($_ -replace '\s+', ' ').Trim() } | Where-Object { $_ })
}

# Inhalt eines Abschnitts mit fester ID: section/aside mit dieser ID oder der umgebende
# Block einer Überschrift mit dieser ID. Leer, wenn es ihn nicht gibt.
function Get-AnhangAbschnitt([string]$Html, [string]$Id) {
    $kennung = [regex]::Escape($Id)
    $m = [regex]::Match($Html, "<section\s[^>]*id=""$kennung""[^>]*>[\s\S]*?</section>")
    if ($m.Success) { return $m.Value }
    $m = [regex]::Match($Html, "<h2\s[^>]*id=""$kennung""[^>]*>[\s\S]*?(?=<h2[\s>]|</section>|</aside>|$)")
    return $m.Value
}

function New-AnhangBefund([string]$Pruefung, [string]$Ort, [string]$Text) {
    return [pscustomobject]@{ Pruefung = $Pruefung; Ort = $Ort; Text = $Text }
}

function Format-AnhangSatz([string]$Satz) {
    if ($Satz.Length -gt 170) { return $Satz.Substring(0, 167) + "..." }
    return $Satz
}

# Aussagen, die auf jeder Seite gelten: Zahlen, Namen zu Kürzeln, verbotene Aussagen.
function Test-AnhangAussagen([string]$Html, [string]$Ort, $Fakten) {
    $saetze = @(Get-AnhangSaetze (Remove-Versionshistorie $Html) | Select-Object -Unique)
    $standards = @($Fakten.standards.liste)
    $entwuerfe = @($standards | Where-Object reifegrad -ne "verbindlich").Count
    foreach ($satz in $saetze) {
        $kurz = Format-AnhangSatz $satz
        if ($standards.Count -gt 0) {
            # Kleine Zahlen meinen eine Auswahl ("zwei Standards aus der Familie"), ab fünf die ganze Familie.
            foreach ($m in [regex]::Matches($satz, "(?i)$script:ZahlMuster\s+(?:\p{L}+\s+)?Standards(?!\p{L}|-)")) {
                $wert = Get-ZahlWert $m.Groups['zahl'].Value
                $meintEntwuerfe = $wert -eq $entwuerfe -and $satz -match '(?i)übrige|Entw[uü]rf'
                if ($wert -ge 5 -and $wert -ne $standards.Count -and -not $meintEntwuerfe) {
                    New-AnhangBefund "standards-anzahl" $Ort "nennt $wert Standards, richtig sind $($standards.Count): $kurz"
                }
            }
            # "KÜRZEL – Name" am Satzanfang muss zur Faktenliste passen. Ein Bindestrich zählt nur
            # mit Leerzeichen als Trenner, sonst ist es ein Wort wie "REST-Schnittstellen".
            $m = [regex]::Match($satz, '^(?<k>[A-Z]{2,5})(?:\s*[–:]\s*|\s+-\s+)(?<n>\p{L}.*)$')
            if ($m.Success) {
                $standard = $standards | Where-Object kuerzel -ceq $m.Groups['k'].Value | Select-Object -First 1
                if ($standard -and -not $m.Groups['n'].Value.StartsWith($standard.name, [System.StringComparison]::OrdinalIgnoreCase)) {
                    New-AnhangBefund "standards-name" $Ort "$($standard.kuerzel) heißt '$($standard.name)': $kurz"
                }
            }
        }
        if (@($Fakten.fachreports).Count -gt 0) {
            foreach ($m in [regex]::Matches($satz, "(?i)$script:ZahlMuster\s+(?:\p{L}+\s+)?Fachreports(?!\p{L}|-)")) {
                $wert = Get-ZahlWert $m.Groups['zahl'].Value
                if ($wert -ne @($Fakten.fachreports).Count) {
                    New-AnhangBefund "fachreports-anzahl" $Ort "nennt $wert Fachreports, richtig sind $(@($Fakten.fachreports).Count): $kurz"
                }
            }
        }
        foreach ($regel in @($Fakten.verbotene_aussagen)) {
            if ($satz -match $regel.muster -and -not ($regel.ausser -and $satz -match $regel.ausser)) {
                New-AnhangBefund $regel.id $Ort "$($regel.richtig): $kurz"
            }
        }
    }
}

# Was nur die Buchfassung betrifft: Liste der Standards, Fachreports, Pflichtaussagen je
# Abschnitt, Bilder im Anhang und der Abgleich der Faktenliste für diese Version.
function Test-AnhangBuch([string]$Html, [string]$Ort, $Fakten, [string]$Version) {
    $standards = @($Fakten.standards.liste)
    if ($standards.Count -gt 0) {
        $abschnitt = Get-AnhangAbschnitt $Html $Fakten.standards.abschnitt
        $gefunden = @(Get-AnhangSaetze $abschnitt | ForEach-Object { [regex]::Match($_, '^(?<k>[A-Z]{2,5})(?:\s*–\s*|\s+-\s+)\p{L}') } |
            Where-Object Success | ForEach-Object { $_.Groups['k'].Value })
        foreach ($k in $standards.kuerzel) {
            if ($k -cnotin $gefunden) { New-AnhangBefund "standards-liste" $Ort "Standard $k fehlt in #$($Fakten.standards.abschnitt)" }
        }
        foreach ($k in $gefunden) {
            if ($k -cnotin $standards.kuerzel) { New-AnhangBefund "standards-liste" $Ort "Standard $k in #$($Fakten.standards.abschnitt) steht nicht in der Faktenliste" }
        }
        # Die Standards liegen in privaten Repositories, die die öffentliche CI nicht liest.
        # Darum muss der Abgleich je Version in der Faktenliste bestätigt sein.
        if ($Version -and [version]$Fakten.standards.abgeglichen_fuer_version -lt [version]$Version) {
            New-AnhangBefund "standards-abgleich" $Ort "Faktenliste ist für v$($Fakten.standards.abgeglichen_fuer_version) gegen die Standards-Repositories abgeglichen, die Buchfassung ist v$Version (anhang-pruefen.ps1 -Standards, dann abgeglichen_fuer_version setzen)"
        }
    }
    foreach ($regel in @($Fakten.pflichtaussagen)) {
        $text = (Get-AnhangSaetze (Get-AnhangAbschnitt $Html $regel.abschnitt)) -join " "
        if ($text -notmatch $regel.muster) { New-AnhangBefund $regel.id $Ort "in #$($regel.abschnitt) fehlt: $($regel.richtig)" }
    }
    # Bilder kann kein Skript verstehen. Es merkt aber, wenn ein Bild neu, geändert oder weg ist.
    # Verglichen werden Inhalt und Abschnitt, auch bei direkt eingebetteten SVG-Grafiken.
    $bilder = @($Fakten.bilder)
    $imBuch = @()
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        foreach ($block in [regex]::Matches($Html, '<section\s[^>]*?class="[^"]*\bappendix\b[^"]*"[^>]*>[\s\S]*?</section>')) {
            $id = [regex]::Match($block.Value, '\sid="(?<id>kap-[^"]+)"').Groups['id'].Value
            foreach ($m in [regex]::Matches($block.Value, '<img\s[^>]*?src="(?:data:image/[a-z+]+;base64,(?<b64>[^"]+)|(?<datei>[^"]+))"|(?<svg><svg\b[\s\S]*?</svg>)')) {
                if ($m.Groups['datei'].Success) {
                    New-AnhangBefund "bild-ungeprueft" $Ort "Bild in #$id ist nicht eingebettet ($($m.Groups['datei'].Value)) und kann nicht verglichen werden"
                    continue
                }
                $inhalt = if ($m.Groups['svg'].Success) { [System.Text.Encoding]::UTF8.GetBytes($m.Groups['svg'].Value.Replace("`r`n", "`n")) } else { [System.Convert]::FromBase64String($m.Groups['b64'].Value) }
                $hash = ([System.BitConverter]::ToString($sha.ComputeHash([byte[]]$inhalt)) -replace '-', '').ToLowerInvariant()
                $imBuch += $hash
                if ($hash -notin $bilder.sha256) {
                    New-AnhangBefund "bild-ungeprueft" $Ort "Bild in #$id ist neu oder geändert (SHA-256 $hash): gegen den Text ansehen, dann in die Faktenliste eintragen"
                } elseif ($id -notin @($bilder | Where-Object sha256 -eq $hash).abschnitt) {
                    New-AnhangBefund "bild-ungeprueft" $Ort "Bild in #$id gehört laut Faktenliste zu #$(@($bilder | Where-Object sha256 -eq $hash).abschnitt -join ', #'): vertauscht oder verschoben"
                }
            }
        }
    } finally { $sha.Dispose() }
    foreach ($bild in $bilder) {
        if ($bild.sha256 -notin $imBuch) { New-AnhangBefund "bild-fehlt" $Ort "Bild '$($bild.titel)' aus der Faktenliste ist nicht mehr im Anhang" }
    }
}

# Liest die Übersicht der Standards-Familie (YAML, nur die vier gebrauchten Felder) und
# vergleicht Anzahl, Kürzel, Namen und Reifegrad mit der Faktenliste.
function Test-AnhangStandards([string]$YamlText, $Fakten) {
    $ort = "Standards-Übersicht"
    $teil = [regex]::Match($YamlText, '(?ms)^standards:[^\n]*\n(?<t>.*?)(?=^\S|\z)').Groups['t'].Value
    $quelle = @([regex]::Split($teil, '(?m)^  - (?=id:)') | Where-Object { $_ -match '^id:' } | ForEach-Object {
        [pscustomobject]@{
            Kuerzel = [regex]::Match($_, '(?m)^    kurzname:\s*["'']?(?<v>[^"''\r\n#]+)').Groups['v'].Value.Trim()
            Name = [regex]::Match($_, '(?m)^    name:\s*["'']?(?<v>[^"''\r\n#]+)').Groups['v'].Value.Trim()
            Reifegrad = [regex]::Match($_, '(?m)^    reifegrad:\s*["'']?(?<v>[^"''\s#]+)').Groups['v'].Value
        }
    })
    if ($quelle.Count -eq 0) { New-AnhangBefund "standards-quelle" $ort "keine Standards lesbar"; return }
    # Namen gelten als gleich, wenn Hauptteil oder Klammerzusatz ohne Bindestriche übereinstimmen.
    $teile = { param($n) @([regex]::Match($n, '^[^(]+').Value, [regex]::Match($n, '\((?<k>[^)]*)\)').Groups['k'].Value) |
        ForEach-Object { ($_ -replace '[-\s]+', ' ').Trim().ToLowerInvariant() } | Where-Object { $_ } }
    $liste = @($Fakten.standards.liste)
    foreach ($q in $quelle) {
        $f = $liste | Where-Object kuerzel -ceq $q.Kuerzel | Select-Object -First 1
        if (-not $f) { New-AnhangBefund "standards-quelle" $ort "$($q.Kuerzel) fehlt in der Faktenliste"; continue }
        $gleich = @(& $teile $q.Name | Where-Object { $_ -in @(& $teile $f.name) })
        if ($gleich.Count -eq 0) { New-AnhangBefund "standards-quelle" $ort "$($q.Kuerzel): Name weicht ab, dort '$($q.Name)', Faktenliste '$($f.name)'" }
        if ($q.Reifegrad -ne $f.reifegrad) { New-AnhangBefund "standards-quelle" $ort "$($q.Kuerzel): Reifegrad dort '$($q.Reifegrad)', Faktenliste '$($f.reifegrad)'" }
    }
    foreach ($f in $liste) {
        if ($f.kuerzel -cnotin $quelle.Kuerzel) { New-AnhangBefund "standards-quelle" $ort "$($f.kuerzel) steht in der Faktenliste, aber nicht in der Übersicht" }
    }
}

# Trennt Fehler von Hinweisen: bekannte Abweichungen sind nur unterhalb von offen_bis geduldet.
function Split-AnhangBefunde([object[]]$Befunde, $Fakten, [string]$Version) {
    $fehler = @(); $hinweise = @()
    foreach ($b in @($Befunde | Where-Object { $_ })) {
        $bekannt = @($Fakten.bekannte_abweichungen | Where-Object { $_ -and $_.pruefung -eq $b.Pruefung -and $b.Ort -like $_.ort }) | Select-Object -First 1
        $zeile = "$($b.Ort): [$($b.Pruefung)] $($b.Text)"
        if ($bekannt -and $Version -and [version]$Version -lt [version]$bekannt.offen_bis) {
            $hinweise += "$zeile (bekannt, zu klären bis v$($bekannt.offen_bis))"
        } else { $fehler += $zeile }
    }
    return [pscustomobject]@{ Fehler = $fehler; Hinweise = $hinweise }
}

# Prüft das ganze Projekt: Buchfassung und alle öffentlichen Seiten aus Get-PaketDateien
# (gemeinsam.ps1). Eine neue Seite wird damit ohne weitere Pflege mitgeprüft.
function Test-AnhangProjekt([string]$Projekt, $Fakten, [string]$Version) {
    $quelle = "source/fahrt-zum-kunden.html"
    $html = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $Projekt $quelle)
    $befunde = @(Test-AnhangAussagen $html $quelle $Fakten) + @(Test-AnhangBuch $html $quelle $Fakten $Version)
    $seiten = @(Get-PaketDateien $Projekt | Where-Object { $_ -match '\.(html|txt)$' -and $_ -notlike "assets/*" -and $_ -ne "story/current/fahrt-zum-kunden.html" } |
        Where-Object { Test-Path -LiteralPath (Join-Path $Projekt $_) -PathType Leaf })
    foreach ($seite in $seiten) {
        $befunde += @(Test-AnhangAussagen (Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $Projekt $seite)) $seite $Fakten)
    }
    $ergebnis = Split-AnhangBefunde $befunde $Fakten $Version
    $ergebnis | Add-Member -NotePropertyName Seiten -NotePropertyValue ($seiten.Count + 1)
    return $ergebnis
}
