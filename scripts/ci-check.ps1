# Gemeinsame, plattformunabhängige Qualitätsprüfung für lokal und GitHub Actions.
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $projectRoot
$failures = [System.Collections.Generic.List[string]]::new()

. (Join-Path $PSScriptRoot "gemeinsam.ps1")
. (Join-Path $PSScriptRoot "anhang-auswerten.ps1")

# Diese Dateien bilden die minimale veröffentlichungsfähige Website.
$requiredFiles = @(
    ".htaccess", "index.html", "lesen.html", "anhang.html", "pdf.html", "handout.html", "handout-pdf.html", "admin.html", "impressum.html", "datenschutz.html", "werkstatt.html", "systemlandschaft.html",
    "story/current/fahrt-zum-kunden.html", "story/current/geschichte.pdf", "story/current/workshop-handout.html", "story/current/workshop-handout.pdf",
    "assets/img/reling-it-logo.svg", "assets/img/favicon.png",
    "assets/css/styles.css", "assets/css/legal.css", "assets/css/systemlandschaft.css", "assets/js/systemlandschaft.js",
    "assets/js/app.js", "assets/js/admin.js", "assets/js/pdf-viewer.js", "assets/js/story-viewer.js", "assets/js/handout-viewer.js",
    "assets/js/supabase-config.js", "supabase/setup.sql", "supabase/config.toml",
    "supabase/functions/submit-feedback/index.ts", "supabase/tests/security-checks.sql",
    "source/fahrt-zum-kunden.html", "source/Die-Fahrt-zum-Kunden.pdf"
)
foreach ($file in $requiredFiles) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
        $failures.Add("Pflichtdatei fehlt: $file")
    }
}

# Sicherheitsinvarianten: Die folgenden Prüfungen verhindern, dass spätere
# Änderungen MFA, Rate-Limit oder die Viewer-Sandbox unbemerkt abschalten.
$adminText = Get-Content -Raw -LiteralPath "assets/js/admin.js"
$adminHtmlText = Get-Content -Raw -LiteralPath "admin.html"
$feedbackClientText = Get-Content -Raw -LiteralPath "assets/js/app.js"
$setupText = Get-Content -Raw -LiteralPath "supabase/setup.sql"
$edgeText = Get-Content -Raw -LiteralPath "supabase/functions/submit-feedback/index.ts"
$supabaseConfigText = Get-Content -Raw -LiteralPath "supabase/config.toml"
$viewerTexts = @(
    Get-Content -Raw -LiteralPath "lesen.html"
    Get-Content -Raw -LiteralPath "handout.html"
    if (Test-Path -LiteralPath "anhang.html") { Get-Content -Raw -LiteralPath "anhang.html" }
)
if ($adminText -notmatch '/factors/.+/challenge' -or $adminText -notmatch '/factors/.+/verify') {
    $failures.Add("Adminbereich enthält keinen vollständigen MFA-Challenge-/Verify-Ablauf")
}
if ($adminText -notmatch 'authRequest\("/user"\)' -or $adminText -match 'const factors = await authRequest\("/factors"\)') {
    $failures.Add("Adminbereich liest MFA-Faktoren nicht über den unterstützten Benutzer-Endpunkt")
}
if ($adminText -notmatch 'data:image/svg\+xml[^`]*\$\{encodeURIComponent\(qrCode\)\}') {
    $failures.Add("Adminbereich kann den von Supabase gelieferten SVG-QR-Code nicht sicher anzeigen")
}
# Die Content-Security-Policy in .htaccess erlaubt Bilder nur von 'self' und
# data:. Ein QR-Code als blob:-Adresse bliebe im Browser leer.
if ($adminText -match 'createObjectURL') {
    $failures.Add("Adminbereich zeigt Bilder über eine blob:-Adresse an, die die Content-Security-Policy sperrt")
}
if ($adminText -notmatch 'trimStart\(\)\.startsWith\("<"\)') {
    $failures.Add("Adminbereich erkennt keinen SVG-QR-Code mit XML-Deklaration")
}
if ($adminText -notmatch 'factor\.status === "unverified"' -or $adminText -notmatch 'method:\s*"DELETE"') {
    $failures.Add("Adminbereich bereinigt keinen abgebrochenen unbestätigten MFA-Faktor")
}
if ($adminText -notmatch 'issuer:\s*"https://berndmarnau\.de/relingit"') {
    $failures.Add("MFA-Eintrag besitzt keinen eindeutig erkennbaren Reling-IT-Herausgeber")
}
if ($adminText -notmatch 'validateStoryFiles' -or $adminText -notmatch 'Die gewählte HTML-Datei ist der Viewer') {
    $failures.Add("Adminbereich verhindert keinen versehentlichen Viewer-Upload als Geschichte")
}
if ($adminText -notmatch 'aal2') {
    $failures.Add("Adminbereich prüft den AAL2-Status nicht")
}
if ($adminHtmlText -notmatch 'id="reset-request-form"' -or $adminHtmlText -notmatch 'id="reset-password-form"') {
    $failures.Add("Adminbereich enthält keinen vollständigen Passwort-Rücksetzdialog")
}
if ($adminText -notmatch '/recover\?redirect_to=' -or $adminText -notmatch 'method:\s*"PUT"' -or $adminText -notmatch 'recoveryRedirectUrl') {
    $failures.Add("Adminbereich enthält keinen vollständigen Supabase-Passwort-Rücksetzablauf")
}
if ($setupText -notmatch "auth\.jwt\(\)\s*->>\s*'aal'.*'aal2'") {
    $failures.Add("Supabase-RLS erzwingt AAL2 nicht serverseitig")
}
if ($setupText -notmatch 'revoke all on table public\.reader_feedback from anon, authenticated') {
    $failures.Add("Direkter anonymer Feedbackzugriff ist nicht explizit entzogen")
}
if ($feedbackClientText -match '/rest/v1/reader_feedback' -or $feedbackClientText -notmatch '/functions/v1/submit-feedback') {
    $failures.Add("Feedback läuft nicht ausschließlich über die Edge Function")
}
if ($edgeText -notmatch 'FEEDBACK_HASH_SALT' -or $edgeText -notmatch 'submit_reader_feedback') {
    $failures.Add("Edge Function enthält keinen pseudonymen serverseitigen Rate-Limit-Ablauf")
}
if ($supabaseConfigText -notmatch 'verify_jwt\s*=\s*false') {
    $failures.Add("Öffentliche Feedbackfunktion ist nicht korrekt konfiguriert")
}
foreach ($viewerText in $viewerTexts) {
    if ($viewerText -match 'sandbox="[^"]*allow-scripts') {
        $failures.Add("Viewer erlaubt Skriptausführung in eingebetteten Dokumenten")
    }
}

# Jedes interne Inhaltsverzeichnisziel der Geschichte muss tatsächlich als ID
# existieren. So wird kein Paket mit scheinbar anklickbaren, aber wirkungslosen
# Kapitellinks veröffentlicht.
$storyHtmlText = Get-Content -Raw -LiteralPath "story/current/fahrt-zum-kunden.html"
$storyIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
[regex]::Matches($storyHtmlText, '\sid\s*=\s*["''](?<id>[^"'']+)["'']', 'IgnoreCase') | ForEach-Object {
    [void]$storyIds.Add([System.Net.WebUtility]::HtmlDecode($_.Groups['id'].Value))
}
$storyInternalLinks = [regex]::Matches($storyHtmlText, 'href\s*=\s*["'']#(?<target>[^"'']*)["'']', 'IgnoreCase')
foreach ($link in $storyInternalLinks) {
    $target = [uri]::UnescapeDataString([System.Net.WebUtility]::HtmlDecode($link.Groups['target'].Value))
    if ($target -and -not $storyIds.Contains($target)) {
        $failures.Add("Interner Story-Link hat kein Ziel: #$target")
    }
}
if ($storyInternalLinks.Count -eq 0) {
    $failures.Add("Geschichte enthält keine prüfbaren internen Inhaltsverzeichnis-Links")
}

# Anhang-Seite (R07, R46): anhang.html schneidet die Blöcke section.appendix im
# Browser aus der Buchfassung heraus und baut daraus ihr Inhaltsverzeichnis.
# Dafür braucht jeder Block eine Überschrift (h2) und eine eindeutige, stabile
# ID: an der section oder, falls dort keine steht, an ihrer ersten h2. Die ID
# hat die Form kap-<name> und kommt im ganzen Buch genau einmal vor. Geprüft
# wird nur die Buchquelle; eine erzeugte Datei gibt es nicht.
function Test-AppendixAnchors([string]$text, [string]$label) {
    $found = [System.Collections.Generic.List[string]]::new()
    $blocks = [regex]::Matches($text, '<section\s+class="appendix"(?<attr>[^>]*)>(?<inhalt>[\s\S]*?)</section>')
    if ($blocks.Count -eq 0) { $found.Add("${label}: keine Anhang-Blöcke (section.appendix)") }
    $seen = @{}
    foreach ($block in $blocks) {
        $line = ([regex]::Matches($text.Substring(0, $block.Index), "`n")).Count + 1
        $heading = [regex]::Match($block.Groups['inhalt'].Value, '<h2(?<attr>[^>]*)>(?<titel>[\s\S]*?)</h2>')
        $title = if ($heading.Success) {
            ([System.Net.WebUtility]::HtmlDecode([regex]::Replace($heading.Groups['titel'].Value, '<[^>]+>', '')) -replace '\s+', ' ').Trim()
        } else { "" }
        if (-not $title) { $found.Add("${label}: Anhang-Block in Zeile ${line} ohne Überschrift (h2) für das Inhaltsverzeichnis") }
        $sectionId = [regex]::Match($block.Groups['attr'].Value, '\sid="(?<id>[^"]*)"')
        $headingId = if ($heading.Success) { [regex]::Match($heading.Groups['attr'].Value, '\sid="(?<id>[^"]*)"') } else { [System.Text.RegularExpressions.Match]::Empty }
        $id = if ($sectionId.Success) { $sectionId.Groups['id'].Value } elseif ($headingId.Success) { $headingId.Groups['id'].Value } else { "" }
        if (-not $id) {
            $found.Add("${label}: Anhang-Block in Zeile $line ('$title') ohne ID an section.appendix oder an der ersten h2")
        } elseif ($id -notmatch '^kap-[a-z0-9]+(?:-[a-z0-9]+)*$') {
            $found.Add("${label}: Anhang-Block in Zeile $line ('$title'): ID '$id' entspricht nicht dem Muster kap-<name>")
        } elseif ($seen.ContainsKey($id)) {
            $found.Add("${label}: Anhang-Block in Zeile $line ('$title'): ID '$id' schon in Zeile $($seen[$id]) vergeben")
        } else {
            $seen[$id] = $line
            $count = [regex]::Matches($text, '\sid="' + [regex]::Escape($id) + '"').Count
            if ($count -ne 1) { $found.Add("${label}: Anhang-Block in Zeile $line ('$title'): ID '$id' kommt im Buch $count-mal vor") }
        }
    }
    return $found
}

# Versionsnummer und Veröffentlichungsdatum müssen in Landingpage-Logik,
# Leseansicht und eigentlicher Geschichte denselben Stand ausweisen.
$appText = Get-Content -Raw -LiteralPath "assets/js/app.js"
$readerText = Get-Content -Raw -LiteralPath "lesen.html"
$storyText = Get-Content -Raw -LiteralPath "story/current/fahrt-zum-kunden.html"
$sourceStoryText = Get-Content -Raw -LiteralPath "source/fahrt-zum-kunden.html"

$appRelease = [regex]::Match(
    $appText,
    'fallbackRelease\s*=\s*\{[\s\S]*?version:\s*"(?<version>[^"]+)"[\s\S]*?date:\s*"(?<date>[^"]+)"'
)
$readerRelease = [regex]::Match(
    $readerText,
    'id="story-release"[^>]*>\s*Version\s+(?<version>[^<·]+?)\s*·\s*(?<date>[^<]+?)\s*</strong>'
)
$storyMeta = [regex]::Match(
    $storyText,
    '<div\s+class="cover-meta">(?<content>[\s\S]*?)</div>'
)
$storyDateMatch = if ($storyMeta.Success) {
    [regex]::Match($storyMeta.Groups['content'].Value, '<span>\s*(?<date>\d{2}\.\d{2}\.\d{4})\s*</span>')
} else { [System.Text.RegularExpressions.Match]::Empty }
$storyVersionMatch = if ($storyMeta.Success) {
    [regex]::Match($storyMeta.Groups['content'].Value, '<span>\s*Version\s+(?<version>[^<]+?)\s*</span>')
} else { [System.Text.RegularExpressions.Match]::Empty }

if (-not $appRelease.Success) { $failures.Add("Versionsangabe in assets/js/app.js nicht lesbar") }
if (-not $readerRelease.Success) { $failures.Add("Versionsangabe in lesen.html nicht lesbar") }
# Die Anhang-Seite trägt denselben Rückfallstand wie lesen.html; publish-release.ps1 setzt beide.
if (Test-Path -LiteralPath "anhang.html") {
    $anhangViewerText = Get-Content -Raw -LiteralPath "anhang.html"
    $anhangRelease = [regex]::Match(
        $anhangViewerText,
        'id="story-release"[^>]*>\s*Version\s+(?<version>[^<·]+?)\s*·\s*(?<date>[^<]+?)\s*</strong>'
    )
    if (-not $anhangRelease.Success) {
        $failures.Add("Versionsangabe in anhang.html nicht lesbar")
    } elseif ($readerRelease.Success -and (
        $anhangRelease.Groups['version'].Value.Trim() -ne $readerRelease.Groups['version'].Value.Trim() -or
        $anhangRelease.Groups['date'].Value.Trim() -ne $readerRelease.Groups['date'].Value.Trim())) {
        $failures.Add("Versionsangabe in anhang.html weicht von lesen.html ab")
    }
}
if (-not $storyDateMatch.Success -or -not $storyVersionMatch.Success) {
    $failures.Add("Version oder Datum in der HTML-Geschichte nicht lesbar")
}

if ($appRelease.Success -and $readerRelease.Success -and $storyDateMatch.Success -and $storyVersionMatch.Success) {
    $versions = @(
        $appRelease.Groups['version'].Value.Trim(),
        $readerRelease.Groups['version'].Value.Trim(),
        $storyVersionMatch.Groups['version'].Value.Trim()
    ) | Select-Object -Unique
    if ($versions.Count -ne 1) {
        $failures.Add("Versionsnummern widersprechen sich: $($versions -join ', ')")
    }

    $culture = [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
    $storyDate = [datetime]::ParseExact(
        $storyDateMatch.Groups['date'].Value,
        'dd.MM.yyyy',
        $culture
    ).ToString('d. MMMM yyyy', $culture)
    $dates = @(
        $appRelease.Groups['date'].Value.Trim(),
        $readerRelease.Groups['date'].Value.Trim(),
        $storyDate
    ) | Select-Object -Unique
    if ($dates.Count -ne 1) {
        $failures.Add("Veröffentlichungsdaten widersprechen sich: $($dates -join ', ')")
    }
}

# Die statische Seitenzahl der Landingpage muss dem Rückfallwert entsprechen.
$landingText = Get-Content -Raw -LiteralPath "index.html"
$appPageCount = [regex]::Match($appText, 'fallbackRelease\s*=\s*\{[\s\S]*?pageCount:\s*(?<count>\d+)')
$landingPageCounts = [regex]::Matches($landingText, '<span\s+data-page-count>(?<count>\d+)</span>')
if (-not $appPageCount.Success) {
    $failures.Add("Seitenzahl in assets/js/app.js nicht lesbar")
} elseif ($landingPageCounts.Count -ne 1) {
    $failures.Add("Seitenzahl in index.html nicht eindeutig lesbar (<span data-page-count>)")
} elseif ($landingPageCounts[0].Groups['count'].Value -ne $appPageCount.Groups['count'].Value) {
    $failures.Add("Seitenzahlen widersprechen sich: index.html $($landingPageCounts[0].Groups['count'].Value), app.js $($appPageCount.Groups['count'].Value)")
}

# Vollständigkeit der Buchquelle: Jede Pflichtstelle wird mit Namen gemeldet,
# wenn sie fehlt oder dem Deckblatt widerspricht. Erkennungsregeln siehe
# docs/NEUE-GESCHICHTE.md und docs/vorlagen/EINBAU-CHECKLISTE.md.
function Test-StoryCompleteness([string]$text, [string]$label) {
    $found = [System.Collections.Generic.List[string]]::new()

    # Deckblatt: div.cover-meta mit "Version X.YY" und Datum TT.MM.JJJJ.
    $cover = [regex]::Match($text, '<div\s+class="cover-meta">(?<c>[\s\S]*?)</div>')
    $coverVersion = $null
    $coverDate = $null
    if (-not $cover.Success) {
        $found.Add("${label}: Deckblatt (div.cover-meta) fehlt")
    } else {
        $v = [regex]::Match($cover.Groups['c'].Value, '<span>\s*Version\s+(?<v>\d+\.\d+)\s*</span>')
        $d = [regex]::Match($cover.Groups['c'].Value, '<span>\s*(?<d>\d{2}\.\d{2}\.\d{4})\s*</span>')
        if ($v.Success) { $coverVersion = $v.Groups['v'].Value } else { $found.Add("${label}: Deckblatt ohne Version (<span>Version X.YY</span>)") }
        if ($d.Success) { $coverDate = $d.Groups['d'].Value } else { $found.Add("${label}: Deckblatt ohne Datum (<span>TT.MM.JJJJ</span>)") }
    }

    # Cover-Hinweis: p.cover-whatsnew mit "Neu in vX.YY" passend zum Deckblatt.
    $whatsNew = [regex]::Match($text, '<p\s+class="cover-whatsnew">\s*<span\s+class="tag">\s*Neu in v(?<v>\d+\.\d+)\s*</span>')
    if (-not $whatsNew.Success) {
        $found.Add("${label}: Cover-Hinweis (p.cover-whatsnew mit 'Neu in vX.YY') fehlt")
    } elseif ($coverVersion -and $whatsNew.Groups['v'].Value -ne $coverVersion) {
        $found.Add("${label}: Cover-Hinweis nennt v$($whatsNew.Groups['v'].Value), Deckblatt Version $coverVersion")
    }

    # Drei Deckblatt-Boxen, jeweils genau einmal und in box-shell gehüllt.
    foreach ($box in @(
        @{ name = "Zur Einordnung"; pattern = '<div\s+class="box-shell">\s*<p\s+class="disclaimer">\s*<b>Zur Einordnung:</b>' },
        @{ name = "Aufbau in zwei Teilen"; pattern = '<div\s+class="box-shell">\s*<p\s+class="disclaimer">\s*<b>Aufbau in zwei Teilen:</b>' },
        @{ name = "Ausgangslage"; pattern = '<div\s+class="box-shell">\s*<div\s+class="intro">\s*<p>\s*<b>Ausgangslage:</b>' }
    )) {
        $count = [regex]::Matches($text, $box.pattern).Count
        if ($count -ne 1) {
            $found.Add("${label}: Deckblatt-Box '$($box.name)' ist $count-mal vorhanden (erwartet genau einmal, in div.box-shell)")
        }
    }

    # Personenliste: #kap-personen mit vollständigen Einträgen, Navis und Lumen dabei.
    # Der Block endet nach dem letzten Eintrag (tenure und person), danach schließen table-people und intro.
    $people = [regex]::Match($text, 'id="kap-personen"[\s\S]*?<div\s+class="table-people">(?<p>[\s\S]*?</div>\s*</div>)\s*</div>\s*</div>')
    if (-not $people.Success) {
        $found.Add("${label}: Personenliste (#kap-personen .table-people) fehlt")
    } else {
        $entries = @($people.Groups['p'].Value -split '<div\s+class="person">' | Select-Object -Skip 1)
        if ($entries.Count -eq 0) { $found.Add("${label}: Personenliste ohne Einträge") }
        $names = @()
        foreach ($entry in $entries) {
            $name = [regex]::Match($entry, '<div\s+class="name">(?<v>[^<]*)</div>').Groups['v'].Value.Trim()
            $names += $name
            foreach ($field in @("badge", "name", "role", "tenure")) {
                $filled = [regex]::IsMatch($entry, "<div\s+class=""$field[^""]*"">\s*[^<\s][^<]*</div>")
                # Bildmarke statt Kürzel (PR #6): Das Badge gilt als gefüllt, wenn es ein Bild mit nicht leerem alt-Text enthält.
                if (-not $filled -and $field -eq "badge") {
                    $filled = [regex]::IsMatch($entry, '<div\s+class="badge[^"]*">\s*<img\s[^>]*\balt="[^"\s][^"]*"[^>]*>\s*</div>')
                }
                if (-not $filled) {
                    $found.Add("${label}: Personenliste, Eintrag '$name': Feld '$field' fehlt oder ist leer")
                }
            }
        }
        foreach ($required in @("Navis", "Lumen")) {
            if ($required -notin $names) { $found.Add("${label}: Personenliste ohne '$required'") }
        }
    }

    # Mini-Inhaltsverzeichnis: drei Gruppen, jedes Kapitel und jeder Anhang mit ID verlinkt.
    $toc = [regex]::Match($text, '<nav\s+class="cover-toc"[\s\S]*?</nav>')
    if (-not $toc.Success) {
        $found.Add("${label}: Mini-Inhaltsverzeichnis (nav.cover-toc) fehlt")
    } else {
        $tocLabels = @([regex]::Matches($toc.Value, 'class="cover-toc-label">(?<l>[^<]*)</span>') | ForEach-Object {
            [System.Net.WebUtility]::HtmlDecode($_.Groups['l'].Value) -replace '\s+', ' '
        })
        foreach ($group in @("Teil 1", "Teil 2", "Anhang")) {
            if (-not ($tocLabels | Where-Object { $_ -like "$group*" })) {
                $found.Add("${label}: Mini-Inhaltsverzeichnis ohne Gruppe '$group'")
            }
        }
        $tocTargets = @([regex]::Matches($toc.Value, 'href="#(?<t>[^"]+)"') | ForEach-Object { $_.Groups['t'].Value })
        $chapterIds = @(
            [regex]::Matches($text, '<h2\s+id="(?<id>kap-[^"]+)"') | ForEach-Object { $_.Groups['id'].Value }
            [regex]::Matches($text, '<section\s+class="appendix"\s+id="(?<id>kap-[^"]+)"') | ForEach-Object { $_.Groups['id'].Value }
        )
        foreach ($id in $chapterIds) {
            if ($id -notin $tocTargets) { $found.Add("${label}: Kapitel #$id fehlt im Mini-Inhaltsverzeichnis") }
        }
    }

    # Versionshistorie: jede Zeile mit Version und Datum, aufsteigend, letzte Zeile = Deckblatt.
    $history = [regex]::Match($text, 'id="kap-versionen"[\s\S]*?<table\s+class="vtable">[\s\S]*?<tbody>(?<b>[\s\S]*?)</tbody>')
    if (-not $history.Success) {
        $found.Add("${label}: Versionshistorie (#kap-versionen table.vtable) fehlt")
    } else {
        $rowCount = [regex]::Matches($history.Groups['b'].Value, '<tr>').Count
        $rows = @([regex]::Matches($history.Groups['b'].Value, '<tr>\s*<td>(?<v>\d+\.\d+)</td>\s*<td>(?<d>\d{2}\.\d{2}\.\d{4})</td>'))
        if ($rows.Count -ne $rowCount) {
            $found.Add("${label}: Versionshistorie: $($rowCount - $rows.Count) von $rowCount Zeilen ohne lesbare Version (X.YY) oder Datum (TT.MM.JJJJ)")
        }
        for ($i = 1; $i -lt $rows.Count; $i++) {
            if ([version]$rows[$i].Groups['v'].Value -le [version]$rows[$i - 1].Groups['v'].Value) {
                $found.Add("${label}: Versionshistorie nicht aufsteigend: $($rows[$i - 1].Groups['v'].Value) vor $($rows[$i].Groups['v'].Value)")
            }
        }
        if ($rows.Count -gt 0 -and $coverVersion -and $coverDate) {
            $last = $rows[$rows.Count - 1]
            if ($last.Groups['v'].Value -ne $coverVersion -or $last.Groups['d'].Value -ne $coverDate) {
                $found.Add("${label}: Letzter Eintrag der Versionshistorie ($($last.Groups['v'].Value), $($last.Groups['d'].Value)) passt nicht zum Deckblatt ($coverVersion, $coverDate)")
            }
        }
    }
    return $found
}
foreach ($finding in (Test-StoryCompleteness $sourceStoryText "source/fahrt-zum-kunden.html")) {
    $failures.Add($finding)
}
foreach ($finding in (Test-AppendixAnchors $sourceStoryText "source/fahrt-zum-kunden.html")) {
    $failures.Add("Anhang: $finding")
}

# Anhang, Website und Systemlandschaft gegen eine gemeinsame Faktenliste
# (docs/ANHANG-PRUEFUNG.md). Bekannte Abweichungen sind bis zur genannten Version
# nur ein Hinweis, ab dieser Version ein Fehler. Fehlt die Liste, ist das ein Fehler.
$anhangFaktenDatei = "docs/anhang-fakten.json"
if (-not (Test-Path -LiteralPath $anhangFaktenDatei -PathType Leaf)) {
    $failures.Add("Faktenliste für den Anhang fehlt: $anhangFaktenDatei")
} elseif ($storyVersionMatch.Success) {
    $anhangFakten = Get-Content -Raw -Encoding utf8 -LiteralPath $anhangFaktenDatei | ConvertFrom-Json
    $anhangErgebnis = Test-AnhangProjekt $projectRoot $anhangFakten $storyVersionMatch.Groups['version'].Value.Trim()
    $anhangErgebnis.Hinweise | ForEach-Object { Write-Host "Hinweis: Anhang: $_" }
    $anhangErgebnis.Fehler | ForEach-Object { $failures.Add("Anhang: $_") }
    Write-Host "Anhang gegen Faktenliste geprüft: $($anhangErgebnis.Seiten) Dateien, $(@($anhangErgebnis.Fehler).Count) Fehler, $(@($anhangErgebnis.Hinweise).Count) bekannte Abweichung(en)."
}

# Die freigegebene Rückfallfassung darf niemals hinter dem eindeutigen Eingang
# unter source zurückbleiben. HTML und PDF müssen bytegenau identisch sein.
foreach ($pair in @(
    @("source/fahrt-zum-kunden.html", "story/current/fahrt-zum-kunden.html"),
    @("source/Die-Fahrt-zum-Kunden.pdf", "story/current/geschichte.pdf")
)) {
    if ((Test-Path -LiteralPath $pair[0]) -and (Test-Path -LiteralPath $pair[1])) {
        $sourceHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $pair[0]).Hash
        $publishedHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $pair[1]).Hash
        if ($sourceHash -ne $publishedHash) {
            $failures.Add("Veröffentlichungsfassung ist nicht aktuell: $($pair[1]) weicht von $($pair[0]) ab")
        }
    }
}

# Der letzte Eintrag der Versionshistorie muss Deckblatt-Version und -Datum
# entsprechen. So wird eine neue Datei mit altem Deckblatt sofort abgewiesen.
$historyRows = [regex]::Matches(
    $storyText,
    '<tr>\s*<td>(?<version>\d+\.\d+)</td>\s*<td>(?<date>\d{2}\.\d{2}\.\d{4})</td>',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)
if ($historyRows.Count -eq 0) {
    $failures.Add("Versionshistorie in der HTML-Geschichte nicht lesbar")
} elseif ($storyDateMatch.Success -and $storyVersionMatch.Success) {
    $latestHistory = $historyRows[$historyRows.Count - 1]
    if ($latestHistory.Groups['version'].Value -ne $storyVersionMatch.Groups['version'].Value.Trim()) {
        $failures.Add("Deckblatt-Version stimmt nicht mit letztem Historieneintrag überein")
    }
    if ($latestHistory.Groups['date'].Value -ne $storyDateMatch.Groups['date'].Value) {
        $failures.Add("Deckblatt-Datum stimmt nicht mit letztem Historieneintrag überein")
    }
}

# Externe Google-Fonts sind aus Datenschutzgründen nicht zulässig.
$publicMarkupFiles = Get-ChildItem -Path $projectRoot -Recurse -File |
    Where-Object {
        $_.Extension -in '.html','.css' -and
        $_.FullName -notmatch '[\\/](?:archive|output|tmp)[\\/]'
    }
foreach ($file in $publicMarkupFiles) {
    $text = Get-Content -Raw -LiteralPath $file.FullName
    if ($text -match 'fonts\.(?:googleapis|gstatic)\.com') {
        $failures.Add("Extern geladene Google-Schriftart in $($file.FullName.Substring($projectRoot.Length + 1))")
    }
}

# Podcast: Die drei MP3 liegen bewusst nicht im Repository (Größe, siehe
# docs/PODCAST.md und .gitignore). Sie werden nur lokal vor dem Paketbau
# abgelegt. Fehlen sie, ist das hier kein Fehler, weil GitHub Actions sie nie
# besitzt; build-upload.ps1 bricht in diesem Fall ab (außer mit -OhneAudio).
# Das Cover ist seit R36 versioniert und damit Pflicht. Sind die MP3 vorhanden,
# werden Dateikennung und Größe geprüft; die SHA-256-Prüfung übernimmt
# build-upload.ps1. Die Ausnahme in der Verweisprüfung unten gilt nur für genau
# die fehlenden MP3 und nur in index.html.
$podcastAudioFiles = @(
    "assets/audio/v1-43-01-ki-praxis-statt-hype.mp3",
    "assets/audio/v1-43-02-vergessener-klick.mp3",
    "assets/audio/v1-43-03-gruene-haken.mp3"
)
$podcastCoverFile = "assets/img/reling-it-podcast-cover.png"
$podcastExternalFiles = @($podcastAudioFiles) + $podcastCoverFile
$podcastMissing = @($podcastAudioFiles | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) })
if (-not (Test-Path -LiteralPath $podcastCoverFile -PathType Leaf)) {
    $failures.Add("Podcast-Cover fehlt im Repository: $podcastCoverFile")
    $podcastMissing += $podcastCoverFile
}

# assets/audio/SHA256SUMS.txt ist versioniert und muss genau die drei MP3 mit
# Prüfsumme und Größe in Byte nennen (Format siehe Datei). Diese Prüfung läuft
# auch in CI ohne MP3.
$podcastSumsFile = "assets/audio/SHA256SUMS.txt"
$podcastSizes = @{}
if (-not (Test-Path -LiteralPath $podcastSumsFile -PathType Leaf)) {
    $failures.Add("Podcast-Prüfsummen fehlen: $podcastSumsFile")
} else {
    $podcastHashes = @{}
    foreach ($sumLine in (Get-Content -LiteralPath $podcastSumsFile -Encoding utf8)) {
        $sumMatch = [regex]::Match($sumLine, '^(?<hash>[0-9a-fA-F]{64}) [ *](?<name>\S+)$')
        if ($sumMatch.Success) { $podcastHashes[$sumMatch.Groups['name'].Value] = $sumMatch.Groups['hash'].Value; continue }
        $sizeMatch = [regex]::Match($sumLine, '^#\s*groesse\s+(?<bytes>\d+)\s+(?<name>\S+)\s*$')
        if ($sizeMatch.Success) { $podcastSizes[$sizeMatch.Groups['name'].Value] = [long]$sizeMatch.Groups['bytes'].Value }
    }
    $podcastNames = @($podcastAudioFiles | ForEach-Object { Split-Path -Leaf $_ })
    foreach ($podcastName in $podcastNames) {
        if (-not $podcastHashes.ContainsKey($podcastName)) { $failures.Add("${podcastSumsFile}: Prüfsumme fehlt für $podcastName") }
        if (-not $podcastSizes.ContainsKey($podcastName)) { $failures.Add("${podcastSumsFile}: Größe (# groesse <Byte> <Datei>) fehlt für $podcastName") }
    }
    foreach ($listedName in @(@($podcastHashes.Keys) + @($podcastSizes.Keys) | Sort-Object -Unique)) {
        if ($listedName -notin $podcastNames) { $failures.Add("${podcastSumsFile}: unbekannte Datei $listedName, Liste in ci-check.ps1 anpassen") }
    }
}
foreach ($podcastFile in $podcastExternalFiles) {
    if (-not $landingText.Contains("""$podcastFile""")) {
        $failures.Add("Podcast-Datei wird in index.html nicht mehr verwendet, Liste in ci-check.ps1 anpassen: $podcastFile")
    }
    if ($podcastFile -in $podcastMissing) { continue }
    $podcastStream = [System.IO.File]::OpenRead((Resolve-Path $podcastFile))
    try {
        $podcastHeader = New-Object byte[] 4
        [void]$podcastStream.Read($podcastHeader, 0, 4)
    } finally { $podcastStream.Dispose() }
    if ($podcastFile -eq $podcastCoverFile) {
        if ($podcastHeader[0] -ne 0x89 -or [System.Text.Encoding]::ASCII.GetString($podcastHeader, 1, 3) -ne "PNG") {
            $failures.Add("Podcast-Cover besitzt keine gültige PNG-Kennung: $podcastFile")
        }
    } else {
        if ([System.Text.Encoding]::ASCII.GetString($podcastHeader, 0, 3) -ne "ID3" -and $podcastHeader[0] -ne 0xFF) {
            $failures.Add("Podcast besitzt keine gültige MP3-Kennung: $podcastFile")
        }
        $podcastName = Split-Path -Leaf $podcastFile
        $podcastLength = (Get-Item -LiteralPath $podcastFile).Length
        if ($podcastSizes.ContainsKey($podcastName) -and $podcastSizes[$podcastName] -ne $podcastLength) {
            $failures.Add("Podcast-Größe weicht von ${podcastSumsFile} ab: $podcastFile hat $podcastLength Byte, erwartet $($podcastSizes[$podcastName])")
        }
    }
}
# Jede in index.html eingebundene MP3 muss in SHA256SUMS.txt stehen. So bleibt
# keine Folge einer früheren Reihe verlinkt, nachdem sie ersetzt wurde.
$podcastListedNames = @($podcastAudioFiles | ForEach-Object { Split-Path -Leaf $_ })
foreach ($audioRef in @([regex]::Matches($landingText, 'assets/audio/(?<name>[^"''\s<>]+\.mp3)') | ForEach-Object { $_.Groups['name'].Value } | Sort-Object -Unique)) {
    if ($audioRef -notin $podcastListedNames) {
        $failures.Add("index.html verweist auf eine MP3, die nicht zur aktuellen Reihe gehört: assets/audio/$audioRef")
    }
}

# Podcast-Abschnitt (#podcast): eine Karte je Folge, mit Dauer und mit der
# Größe in Dezimal-MB aus SHA256SUMS.txt; die Bildunterschrift nennt die Anzahl.
if ($landingText -match 'id="podcast"') {
    $podcastCards = @([regex]::Matches($landingText, '(?s)<article class="audio-card">(?<inhalt>.*?)</article>'))
    if ($podcastCards.Count -ne $podcastListedNames.Count) {
        $failures.Add("Podcast-Abschnitt hat $($podcastCards.Count) Karte(n), SHA256SUMS.txt nennt $($podcastListedNames.Count) MP3")
    }
    $deDe = [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
    foreach ($card in $podcastCards) {
        $cardText = $card.Groups['inhalt'].Value
        $cardFile = [regex]::Match($cardText, 'src="assets/audio/(?<name>[^"]+\.mp3)"').Groups['name'].Value
        if (-not $cardFile) { $failures.Add("Podcast-Karte ohne MP3-Quelle in index.html"); continue }
        if ($cardText -notmatch "href=""assets/audio/$([regex]::Escape($cardFile))"" download") {
            $failures.Add("Podcast-Karte ${cardFile}: Download-Link fehlt oder zeigt auf eine andere Datei")
        }
        if ($cardText -notmatch '<span>\d{1,2} Minuten \d{2} Sekunden</span>') {
            $failures.Add("Podcast-Karte ${cardFile}: Dauer im Format '<m> Minuten <ss> Sekunden' fehlt")
        }
        if ($podcastSizes.ContainsKey($cardFile)) {
            $sollMb = ([math]::Round($podcastSizes[$cardFile] / 1e6, 1, [System.MidpointRounding]::AwayFromZero)).ToString('0.0', $deDe)
            if ($cardText -notmatch "MP3 · $([regex]::Escape($sollMb)) MB") {
                $failures.Add("Podcast-Karte ${cardFile}: Größe muss 'MP3 · $sollMb MB' lauten (aus ${podcastSumsFile})")
            }
        }
    }
    $folgenMatch = [regex]::Match($landingText, 'Podcast-Reihe · (?<anzahl>\d+) Folgen')
    if ($folgenMatch.Success -and [int]$folgenMatch.Groups['anzahl'].Value -ne $podcastListedNames.Count) {
        $failures.Add("Bildunterschrift nennt $($folgenMatch.Groups['anzahl'].Value) Folgen, SHA256SUMS.txt $($podcastListedNames.Count)")
    }
}

# Begriff aus der Vorlage des Podcast-Werkzeugs, der auf der Seite falsch wäre
# (die Geschichte nennt sich Kurzgeschichten).
foreach ($falsch in @('Digitalgeschichte')) {
    if ($landingText -match [regex]::Escape($falsch)) { $failures.Add("index.html enthält den Begriff '$falsch'") }
}

# Platzhalter wie {{DAUER_1}} oder {{MB_1}} (Einbau neuer Folgen vor Lieferung
# der MP3) dürfen nicht veröffentlicht werden.
foreach ($platzhalter in [regex]::Matches($landingText, '\{\{[A-Z0-9_]+\}\}')) {
    $failures.Add("Platzhalter in index.html noch nicht ersetzt: $($platzhalter.Value)")
}
# Die sichtbare Quellenangabe bleibt Pflicht, auch ohne Audiodateien. Name des
# Werkzeugs seit v1.45 (Entscheidung Product Owner 27.12.2026, docs/PODCAST.md);
# der alte Name steht nur noch im Zusatz „früher NotebookLM“.
# Geprüft wird die Angabe selbst (p.source-note im Abschnitt #podcast), nicht
# irgendeine Nennung auf der Seite, zum Beispiel in den Fragen zum Podcast.
$landingOhneTags = $landingText -replace '<[^>]+>', ''
# Auskommentiertes zählt nicht als sichtbar.
$landingSichtbar = [regex]::Replace($landingText, '(?s)<!--.*?-->', '')
$podcastAbschnitt = [regex]::Match($landingSichtbar, '(?s)<section\b[^>]*\bid="podcast".*?</section>')
$quellenBereich = if ($podcastAbschnitt.Success) { $podcastAbschnitt.Value } else { $landingSichtbar }
$quellenAngaben = @([regex]::Matches($quellenBereich, '(?s)<p\b[^>]*\bclass="(?:[^"]*\s)?source-note(?:\s[^"]*)?"[^>]*>.*?</p>') | ForEach-Object { ($_.Value -replace '<[^>]+>', '') -replace '\s+', ' ' })
if (@($quellenAngaben | Where-Object { $_ -match 'Google Gemini Notebook \(früher NotebookLM\)' -and $_ -match 'KI-generiert' }).Count -eq 0) {
    $failures.Add("Podcast enthält keine sichtbare Quellenangabe 'Google Gemini Notebook (früher NotebookLM)' und 'KI-generiert'")
}
if ($landingOhneTags -match '(?<!früher )NotebookLM') {
    $failures.Add("index.html nennt den alten Namen NotebookLM ohne den Zusatz 'früher'")
}

# Statische, maschinenlesbare Seiten (buch.html, geschichten/, sitemap.xml;
# Befund 19.12.2026, docs/AUFFINDBARKEIT.md): Sie müssen zur Buchfassung in
# story/current passen, und keine veröffentlichte Kennung darf entfallen.
# Ohne Generator (Mini-Projekte der Tests) wird die Prüfung übersprungen;
# tests/statische-seiten.Tests.ps1 verlangt ihn im echten Projekt.
$staticPagesScript = "scripts/web/build_static_pages.py"
if (Test-Path -LiteralPath $staticPagesScript -PathType Leaf) {
    $python = Get-Python3Aufruf
    if (-not $python) {
        $failures.Add("Python 3 fehlt: $staticPagesScript kann buch.html und geschichten/ nicht prüfen")
    } else {
        $staticOutput = & $python.Befehl @($python.Vorab) -I $staticPagesScript --pruefen --root $projectRoot 2>&1
        if ($LASTEXITCODE -ne 0) {
            $failures.Add("Statische Seiten: $(($staticOutput | ForEach-Object { "$_" }) -join ' | ')")
        } else {
            Write-Host "$staticOutput"
        }
    }
}

# Ringbuch für das Handy (ringbuch/index.html, docs/RINGBUCH.md): muss zur Buchfassung
# in story/current passen. Ohne Generator (Mini-Projekte der Tests) entfällt die Prüfung;
# tests/ringbuch.Tests.ps1 verlangt ihn im echten Projekt.
$ringbuchScript = "scripts/web/build_ringbuch.py"
if (Test-Path -LiteralPath $ringbuchScript -PathType Leaf) {
    $python = Get-Python3Aufruf
    if (-not $python) {
        $failures.Add("Python 3 fehlt: $ringbuchScript kann ringbuch/index.html nicht prüfen")
    } else {
        $ringbuchOutput = & $python.Befehl @($python.Vorab) -I $ringbuchScript --pruefen --root $projectRoot 2>&1
        if ($LASTEXITCODE -ne 0) {
            $failures.Add("Ringbuch: $(($ringbuchOutput | ForEach-Object { "$_" }) -join ' | ')")
        } else {
            $ringbuchOutput | ForEach-Object { Write-Host "$_" }
        }
    }
}

# Prüft lokale Verweise und doppelte IDs in sämtlichen HTML-Dateien des Repos.
# Lokal erzeugte, git-ignorierte Ordner (FTP-Paket unter output/, archive/, tmp/)
# zählen nicht mit: Ihre Kopien würden doppelt gezählt und relative Verweise
# dort falsch auflösen. Gleiche Ausnahme wie bei Google-Fonts und Secret-Schutz.
$htmlFiles = Get-ChildItem -Path $projectRoot -Filter "*.html" -File -Recurse |
    Where-Object { $_.FullName.Substring($projectRoot.Length + 1) -notmatch '^(?:archive|output|tmp)[\\/]' }
foreach ($htmlFile in $htmlFiles) {
    $content = Get-Content -Raw -LiteralPath $htmlFile.FullName
    $relativeHtmlPath = $htmlFile.FullName.Substring($projectRoot.Length + 1)

    $ids = [regex]::Matches($content, '\bid\s*=\s*["'']([^"'']+)["'']') |
        ForEach-Object { $_.Groups[1].Value }
    $duplicates = $ids | Group-Object | Where-Object Count -gt 1
    foreach ($duplicate in $duplicates) {
        $failures.Add("Doppelte ID '$($duplicate.Name)' in $relativeHtmlPath")
    }

    $references = [regex]::Matches($content, '\b(?:href|src)\s*=\s*["'']([^"'']+)["'']')
    foreach ($match in $references) {
        $reference = $match.Groups[1].Value
        if ($reference -match '^(?:https?:|mailto:|tel:|data:|#|javascript:)') { continue }
        $cleanReference = ($reference -split '[?#]')[0]
        if ([string]::IsNullOrWhiteSpace($cleanReference)) { continue }
        # Nur die bekannten, bewusst nicht versionierten Podcast-Dateien (siehe oben).
        # ueber.html (statische Seiten, docs/AUFFINDBARKEIT.md) verlinkt dieselben Folgen.
        if ($relativeHtmlPath -in @("index.html", "ueber.html") -and $cleanReference -in $podcastMissing) { continue }
        $resolved = Join-Path -Path $htmlFile.DirectoryName -ChildPath $cleanReference
        if (-not (Test-Path -LiteralPath $resolved)) {
            $failures.Add("Fehlender lokaler Verweis in ${relativeHtmlPath}: $reference")
        }
    }
}

# Sprungmarken von der Startseite in die Lesefassung (z. B. lesen.html#kap-aufbruch)
# müssen als ID in der Buchfassung existieren. Die allgemeine Prüfung oben
# schneidet den Anker ab und würde einen umbenannten Abschnitt nicht bemerken.
$storyIds = @([regex]::Matches($storyHtmlText, '\bid\s*=\s*["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value })
$indexText = Get-Content -Raw -LiteralPath "index.html"
foreach ($jump in [regex]::Matches($indexText, 'href\s*=\s*["'']lesen\.html#([^"'']+)["'']')) {
    $jumpTarget = $jump.Groups[1].Value
    if ($jumpTarget -notin $storyIds) {
        $failures.Add("Sprungmarke in index.html ohne Ziel in story/current/fahrt-zum-kunden.html: lesen.html#$jumpTarget")
    }
}

# Hinweiskarte der Startseite (Pflegestelle neuigkeiten in assets/js/app.js):
# Ihr Sprungziel muss in der Buchfassung existieren. Weicht ihre Fassungskennung
# von der Version ab, nur ein Hinweis: Die Karte wird je Veröffentlichung von Hand
# gepflegt (Entscheidung Product Owner 11.12.2026).
# Die Startseite liest nur neuigkeiten.neu.link. Damit Kommentare und Texte nicht als
# link: zählen, entstehen zwei gleich lange Fassungen: $appOhneKommentare (Kommentare
# geleert) für die Werte und $appMaske (zusätzlich Zeichenketten geleert) für die Suche.
$jsTeile = '(?<text>"(?:\\.|[^"\\\r\n])*"|''(?:\\.|[^''\\\r\n])*''|`(?:\\[\s\S]|[^`\\])*`)|//[^\r\n]*|/\*[\s\S]*?\*/'
$appOhneKommentare = [regex]::Replace($appText, $jsTeile, { param($teil) if ($teil.Groups['text'].Success) { $teil.Value } else { $teil.Value -replace '[^\r\n]', ' ' } })
$appMaske = [regex]::Replace($appOhneKommentare, $jsTeile, { param($teil) $teil.Value -replace '[^\r\n]', '_' })
$hinweisBlock = [regex]::Match($appMaske, 'const\s+neuigkeiten\s*=\s*\{(?<inhalt>[\s\S]*?)\n\};')
if ($hinweisBlock.Success) {
    # Abschnitt neu auf oberster Ebene des Blocks (Klammern gezählt), Unterobjekte darin geleert.
    $hinweisInhalt = $hinweisBlock.Groups['inhalt']
    $hinweisNeu = [regex]::Match($hinweisInhalt.Value, '^(?:[^{}]|(?<auf>\{)|(?<-auf>\}))*?(?(auf)(?!))(?<=(?:^|,)\s*)neu\s*:\s*\{(?<neu>(?:[^{}]|(?<tief>\{)|(?<-tief>\}))*)(?(tief)(?!))\}').Groups['neu']
    $neuMaske = $hinweisNeu.Value
    while ($neuMaske -match '\{[^{}]*\}') { $neuMaske = [regex]::Replace($neuMaske, '\{[^{}]*\}', { param($teil) '_' * $teil.Length }) }
    $hinweisLinks = [regex]::Matches($neuMaske, '(?<=(?:^|,)\s*)link(?<leer>\s*):(?<wert>[^,]*)')
    if ($hinweisLinks.Count -eq 0) {
        $failures.Add("Hinweiskarte in assets/js/app.js: link: fehlt im Abschnitt neu oder ist anders geschrieben (erwartet: link: `"lesen.html#<Abschnitt>`")")
    }
    foreach ($jump in $hinweisLinks) {
        if ($jump.Groups['leer'].Length -gt 0) {
            $failures.Add("Hinweiskarte in assets/js/app.js: link: hat Leerzeichen vor dem Doppelpunkt")
        }
        $wertStart = $hinweisInhalt.Index + $hinweisNeu.Index + $jump.Groups['wert'].Index
        $linkWert = $appOhneKommentare.Substring($wertStart, $jump.Groups['wert'].Length).Trim()
        if ($linkWert -notmatch '^(?:"(?<ziel>[^"]*)"|''(?<ziel>[^'']*)'')$') {
            $failures.Add("Hinweiskarte in assets/js/app.js: link: steht nicht in Anführungszeichen: $linkWert")
            continue
        }
        $linkZiel = $Matches['ziel']
        if ($linkZiel -cnotmatch '^lesen\.html#(?<abschnitt>.+)$') {
            $failures.Add("Hinweiskarte in assets/js/app.js: link: verweist nicht auf lesen.html#<Abschnitt>: $linkZiel")
            continue
        }
        $jumpTarget = $Matches['abschnitt']
        # IDs unterscheiden im Browser Groß- und Kleinschreibung.
        if ($jumpTarget -cnotin $storyIds) {
            $failures.Add("Sprungmarke der Hinweiskarte in assets/js/app.js ohne Ziel in story/current/fahrt-zum-kunden.html: lesen.html#$jumpTarget")
        }
    }
    $hinweisFassung = [regex]::Match($appOhneKommentare.Substring($hinweisBlock.Index, $hinweisBlock.Length), 'fassung:\s*["''](?<fassung>[^"'']+)["'']')
    if ($hinweisFassung.Success -and $appRelease.Success -and
        $hinweisFassung.Groups['fassung'].Value -ne "v$($appRelease.Groups['version'].Value)") {
        Write-Host "Hinweis: Hinweiskarte in assets/js/app.js hat Fassung $($hinweisFassung.Groups['fassung'].Value), die Version ist $($appRelease.Groups['version'].Value). Inhalt und fassung pflegen (docs/NEUE-GESCHICHTE.md, Hinweiskarte)."
    }
} elseif ($appText -match '\bneuigkeiten\b') {
    $failures.Add("Hinweiskarte in assets/js/app.js: Block 'const neuigkeiten = { ... };' nicht lesbar, Sprungziel und Fassung sind ungeprüft")
}

# Eine schnelle Signaturprüfung erkennt beschädigte oder falsch benannte PDFs.
foreach ($pdfName in @("story/current/geschichte.pdf", "story/current/workshop-handout.pdf", "source/Die-Fahrt-zum-Kunden.pdf")) {
    if (-not (Test-Path -LiteralPath $pdfName)) { continue }
    $stream = [System.IO.File]::OpenRead((Resolve-Path $pdfName))
    try {
        $header = New-Object byte[] 5
        [void]$stream.Read($header, 0, 5)
        if ([System.Text.Encoding]::ASCII.GetString($header) -ne "%PDF-") {
            $failures.Add("Keine gültige PDF-Kennung: $pdfName")
        }
    } finally { $stream.Dispose() }
}

# Öffentliche Publishable Keys sind erlaubt; Secret- und Service-Role-Keys nicht.
$secretPatterns = @(
    'sb_secret_[A-Za-z0-9_-]+',
    'service_role["'']?\s*[:=]\s*["''][^"'']+',
    'ghp_[A-Za-z0-9]{20,}',
    'github_pat_[A-Za-z0-9_]{20,}',
    'AKIA[0-9A-Z]{16}',
    '-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'
)
$scanFiles = Get-ChildItem -Path $projectRoot -Recurse -File |
    Where-Object {
        $_.FullName -notmatch '[\\/](?:\.git|archive|output|tmp)[\\/]' -and
        $_.Extension -in '.js','.html','.md','.sql','.json','.yml','.yaml','.toml'
    }
foreach ($file in $scanFiles) {
    $text = Get-Content -Raw -LiteralPath $file.FullName
    # Große eingebettete Bilder können zufällig wie Schlüsselpräfixe aussehen.
    $text = [regex]::Replace($text, 'data:[^"'']+', '[embedded-data-removed]')
    foreach ($pattern in $secretPatterns) {
        if ($text -match $pattern) {
            $failures.Add("Möglicher Supabase-Secret-Key in $($file.FullName.Substring($projectRoot.Length + 1))")
        }
    }
}

$podcastAudioMissing = @($podcastMissing | Where-Object { $_ -in $podcastAudioFiles })
if ($podcastAudioMissing.Count -gt 0) {
    Write-Host "Hinweis: $($podcastAudioMissing.Count) von $($podcastAudioFiles.Count) Podcast-MP3 liegen nicht vor (in CI erwartet, nicht im Repo; siehe docs/PODCAST.md). build-upload.ps1 baut ohne sie nur mit -OhneAudio ein Paket."
} else {
    Write-Host "OK: $($podcastAudioFiles.Count) Podcast-MP3 lokal vorhanden, Dateikennungen und Größen geprüft."
}

if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Error $_ -ErrorAction Continue }
    throw "CI-Prüfung mit $($failures.Count) Fehler(n) abgebrochen."
}

Write-Host "OK: $($htmlFiles.Count) HTML-Dateien, Version/Datum/Seitenzahl, Vollständigkeit der Buchquelle, lokale Links, PDFs und Secret-Schutz geprüft."
