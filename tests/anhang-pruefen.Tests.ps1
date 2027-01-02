# Pester-Tests für die Anhang-Prüfung (scripts/anhang-auswerten.ps1, docs/ANHANG-PRUEFUNG.md).
# Die Aussagen werden mit der echten Faktenliste geprüft, die Abläufe im Mini-Projekt.

Describe "Anhang gegen Faktenliste" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        . (Join-Path $script:RepoRoot "scripts/gemeinsam.ps1")
        . (Join-Path $script:RepoRoot "scripts/anhang-auswerten.ps1")
        $script:Fakten = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $script:RepoRoot "docs/anhang-fakten.json") | ConvertFrom-Json
        $script:Buch = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $script:RepoRoot "source/fahrt-zum-kunden.html")
        $script:BuchVersion = [regex]::Match($script:Buch, '<span>\s*Version\s+(?<v>\d+\.\d+)').Groups['v'].Value
        function Get-Schluessel($Befunde) { return (@($Befunde | ForEach-Object Pruefung | Sort-Object -Unique) -join ",") }
        function Assert-Gleich($Ist, $Soll) { if ("$Ist" -cne "$Soll") { throw "Erwartet '$Soll', erhalten '$Ist'" } }
    }

    It "hat eine vollständige Faktenliste" {
        if (@($script:Fakten.standards.liste).Count -lt 5) { throw "Standards fehlen" }
        Assert-Gleich (@($script:Fakten.standards.liste | Where-Object reifegrad -notin @("verbindlich", "entwurf")).Count) 0
        if (@($script:Fakten.fachreports).Count -lt 1 -or @($script:Fakten.bilder).Count -lt 1 -or @($script:Fakten.urteil).Count -lt 1) { throw "Abschnitt leer" }
        # Jede Duldung nennt eine bekannte Prüfung und ein Ende.
        $regeln = @("standards-anzahl", "standards-name", "standards-liste", "standards-abgleich", "fachreports-anzahl", "bild-ungeprueft", "bild-fehlt") +
            @($script:Fakten.verbotene_aussagen.id) + @($script:Fakten.pflichtaussagen.id)
        foreach ($b in @($script:Fakten.bekannte_abweichungen | Where-Object { $_ })) {
            if ($b.pruefung -notin $regeln -or $b.offen_bis -notmatch '^\d+\.\d+$' -or -not $b.ort) { throw "Duldung unvollständig: $($b | ConvertTo-Json -Compress)" }
        }
    }

    It "erkennt: <satz>" -TestCases @(
        @{ satz = "Die neun Standards und Versionshistorie."; soll = "standards-anzahl" }
        @{ satz = "Es gibt 12 Standards."; soll = "standards-anzahl" }
        @{ satz = "Alle zehn Standards sind noch Entwürfe."; soll = "standards-alle-entwurf" }
        @{ satz = "SEC – Secure Coding"; soll = "standards-name" }
        @{ satz = "Fünf Fachreports liefern Daten."; soll = "fachreports-anzahl" }
        @{ satz = "Der Audit-Extractor liefert an areport."; soll = "audit-extractor" }
        @{ satz = "Die Report-Familie läuft in der Cloud."; soll = "report-cloud" }
        @{ satz = "areport verdichtet die Ergebnisse, im Hub stehen sie verdichtet."; soll = "areport-verdichtet" }
        @{ satz = "Lumen fragt ausschließlich beim Hub an."; soll = "lumen-nur-hub" }
        @{ satz = "Lumen erstellt Berichte und Maßnahmen."; soll = "lumen-legt-an" }
        @{ satz = "Navis bewertet die Risiken."; soll = "navis-risiken" }
        @{ satz = "Zielbild: erreicht"; soll = "zielbild-erreicht" }
        @{ satz = "SEC - Secure Coding"; soll = "standards-name" }
        @{ satz = "AVKK zeigt, wer welche Aufgabe hat."; soll = "avkk-bedeutung" }
    ) {
        param($satz, $soll)
        Assert-Gleich (Get-Schluessel (Test-AnhangAussagen "<p>$satz</p>" "x.html" $script:Fakten)) $soll
    }

    It "lässt zu: <satz>" -TestCases @(
        @{ satz = "Zehn Standards, davon neun Entwürfe." }
        @{ satz = "Die übrigen neun Standards sind Entwürfe." }
        @{ satz = "Die Arbeitsweise folgt zwei Standards aus der Familie." }
        @{ satz = "SEC <i>&ndash; Security-Standard (Sicherheitsstandard)</i>" }
        @{ satz = "Es sind vier Fachreports ohne Audit-Extractor, sie laufen im lokalen Netz statt in der Cloud." }
        @{ satz = "Zu einem Score verdichtet wird nichts, weder in areport noch im Hub." }
        @{ satz = "Lumen fragt nach Reportdaten ausschließlich beim Hub an." }
        @{ satz = "Im Mockup setzt Navis Prioritäten und schätzt Risiken ein." }
        @{ satz = "Navis schreibt nicht, bewertet keine Risiken." }
        @{ satz = "Navis bewertet weder Risiken noch Termine." }
        @{ satz = "REST-Schnittstellen liefern die Daten." }
        @{ satz = "ADG-Regeln gelten für jede Sitzung." }
        @{ satz = "Neun der zehn Standards sind Entwürfe." }
        @{ satz = "Von den zehn Standards sind neun Entwürfe." }
        @{ satz = "AVKK steht für Aufgabe, Verantwortung, Kompetenzen, Konsequenzen und zeigt, wer welche Aufgabe hat." }
    ) {
        param($satz)
        Assert-Gleich (Get-Schluessel (Test-AnhangAussagen "<p>$satz</p>" "x.html" $script:Fakten)) ""
    }

    It "liest Seitenbeschreibung und Bildtext, aber nicht die Versionshistorie" {
        $html = '<head><meta name="description" content="Die neun Standards"></head><img alt="Fünf Fachreports" src="a.png">' +
            '<section class="appendix" id="kap-versionen"><p>Die acht Standards</p></section>'
        Assert-Gleich (Get-Schluessel (Test-AnhangAussagen $html "x.html" $script:Fakten)) "fachreports-anzahl,standards-anzahl"
    }

    It "meldet ein geändertes, ein fehlendes Bild und einen fehlenden Standard in der Buchfassung" {
        $vorher = Get-Schluessel (Test-AnhangBuch $script:Buch "buch" $script:Fakten $script:BuchVersion)
        if ($vorher -match "bild-|standards-liste") { throw "Ausgangsstand hat schon Befunde: $vorher" }
        $neu = [regex]::new('(?<=id="kap-avkk-quelle"[\s\S]*?base64,).{8}').Replace($script:Buch, "AAAAAAAA", 1)
        $neu = $neu.Replace('<span class="term">SEC ', '<span class="term">Sicherheit ')
        $befunde = Get-Schluessel (Test-AnhangBuch $neu "buch" $script:Fakten $script:BuchVersion)
        foreach ($soll in @("bild-ungeprueft", "bild-fehlt", "standards-liste")) { if ($befunde -notmatch $soll) { throw "$soll fehlt: $befunde" } }
    }

    It "meldet vertauschte Bilder, SVG-Grafiken und Abschnitte mit id vor class" {
        $b64 = [Convert]::ToBase64String([byte[]](1, 2, 3))
        $svg = "<svg><path d='M0 0'/></svg>"
        $hash = { param([byte[]]$b) [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($b)).ToLowerInvariant() }
        $fakten = [pscustomobject]@{ standards = [pscustomobject]@{ liste = @() }; pflichtaussagen = @(); bilder = @(
                [pscustomobject]@{ abschnitt = "kap-a"; titel = "A"; sha256 = (& $hash ([byte[]](1, 2, 3))) }
                [pscustomobject]@{ abschnitt = "kap-b"; titel = "B"; sha256 = (& $hash ([System.Text.Encoding]::UTF8.GetBytes($svg))) }) }
        $seite = { param($a, $b) "<section id=`"kap-a`" class=`"appendix`">$a</section><section class=`"appendix`" id=`"kap-b`">$b</section>" }
        $bild = "<img src=`"data:image/png;base64,$b64`">"
        Assert-Gleich (Get-Schluessel (Test-AnhangBuch (& $seite $bild $svg) "b" $fakten "1.0")) ""
        Assert-Gleich @(Test-AnhangBuch (& $seite $svg $bild) "b" $fakten "1.0").Count 2
        Assert-Gleich (Get-Schluessel (Test-AnhangBuch (& $seite $bild "$svg<svg></svg>") "b" $fakten "1.0")) "bild-ungeprueft"
    }

    It "liest im Abschnitt der Standards zusammengesetzte Wörter nicht als Kürzel" {
        $neu = $script:Buch -replace '(?s)(<section class="appendix" id="kap-sieben-standards">.*?)(</section>)', '$1<p>KI-Agenten folgen ihnen.</p>$2'
        if ($neu -ceq $script:Buch) { throw "Satz nicht eingefügt" }
        if ((Get-Schluessel (Test-AnhangBuch $neu "buch" $script:Fakten $script:BuchVersion)) -match "standards-liste") { throw "KI-Agenten gilt als Kürzel" }
    }

    It "verlangt für eine höhere Version einen neuen Abgleich der Standards" {
        $befunde = Get-Schluessel (Test-AnhangBuch $script:Buch "buch" $script:Fakten "99.0")
        if ($befunde -notmatch "standards-abgleich") { throw "Abgleich nicht verlangt: $befunde" }
    }

    It "duldet eine bekannte Abweichung nur bis zur genannten Version" {
        $fakten = [pscustomobject]@{ bekannte_abweichungen = @([pscustomobject]@{ pruefung = "a"; ort = "x*"; offen_bis = "1.10" }) }
        $befund = @(New-AnhangBefund "a" "x.html" "t")
        Assert-Gleich @((Split-AnhangBefunde $befund $fakten "1.9").Fehler).Count 0
        Assert-Gleich @((Split-AnhangBefunde $befund $fakten "1.9").Hinweise).Count 1
        Assert-Gleich @((Split-AnhangBefunde $befund $fakten "1.10").Fehler).Count 1
        Assert-Gleich @((Split-AnhangBefunde @(New-AnhangBefund "a" "y.html" "t") $fakten "1.9").Fehler).Count 1
    }

    It "vergleicht die Faktenliste mit der Standards-Übersicht" {
        $eintraege = $script:Fakten.standards.liste | ForEach-Object { "  - id: x`n    kurzname: $($_.kuerzel)`n    name: $($_.name -replace '-', ' ') (Zusatz)`n    reifegrad: $($_.reifegrad)`n" }
        $yaml = "meta:`n  a: b`nstandards:`n" + ($eintraege -join "") + "weiteres:`n  - id: y`n"
        Assert-Gleich @(Test-AnhangStandards $yaml $script:Fakten).Count 0
        Assert-Gleich @(Test-AnhangStandards ($yaml -replace 'reifegrad: verbindlich', 'reifegrad: entwurf') $script:Fakten).Count 1
        Assert-Gleich @(Test-AnhangStandards ($yaml -replace 'kurzname: SEC', 'kurzname: NEU') $script:Fakten).Count 2
        Assert-Gleich @(Test-AnhangStandards "leer" $script:Fakten).Count 1
    }

    It "bricht ci-check.ps1 bei falscher Aussage und bei fehlender Faktenliste ab" {
        $projekt = New-MiniProjekt -Ziel (Join-Path $TestDrive "anhang-ci")
        $liste = Join-Path $projekt "docs/anhang-fakten.json"
        $fakten = Get-Content -Raw -Encoding utf8 -LiteralPath $liste | ConvertFrom-Json
        $fakten.fachreports = @("a", "b", "c", "d")
        Write-Utf8Datei $liste ($fakten | ConvertTo-Json -Depth 5)
        $seite = Join-Path $projekt "anhang.html"
        Write-Utf8Datei $seite ((Get-Content -Raw -Encoding utf8 -LiteralPath $seite) -replace '</body>', "<p>Fünf Fachreports</p>`n</body>")
        Assert-Fehlschlag (Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1") 'Anhang: anhang\.html: \[fachreports-anzahl\]'
        Remove-Item -LiteralPath $liste
        Assert-Fehlschlag (Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1") 'Faktenliste für den Anhang fehlt'
    }

    It "nimmt die Urteilspunkte in die Sichtungsliste auf und sperrt G8, wenn sie fehlen" {
        $projekt = New-MiniProjekt -Ziel (Join-Path $TestDrive "anhang-freigabe")
        foreach ($skript in @("freigabe-pruefen.ps1", "sichtung-auswerten.ps1")) {
            Copy-Item -LiteralPath (Join-Path $script:RepoRoot "scripts/$skript") -Destination (Join-Path $projekt "scripts/$skript")
        }
        $liste = Join-Path $projekt "docs/anhang-fakten.json"
        $fakten = Get-Content -Raw -Encoding utf8 -LiteralPath $liste | ConvertFrom-Json
        $fakten.urteil = @([pscustomobject]@{ titel = "Anhang: Bilder gegen Text"; pruefpunkt = "angesehen" })
        $fakten.standards.liste = @([pscustomobject]@{ kuerzel = "ADG"; name = "Test"; reifegrad = "entwurf" })
        Write-Utf8Datei $liste ($fakten | ConvertTo-Json -Depth 5)
        $argumente = @("-OhnePester", "-OhneGh")
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente $argumente)
        $sichtung = Join-Path $projekt "reports/SICHTUNG-v1.02.md"
        $bericht = Join-Path $projekt "reports/FREIGABE-v1.02.md"
        $text = Get-Content -Raw -Encoding utf8 -LiteralPath $sichtung
        if ($text -notmatch '\| G5 \| Anhang: Bilder gegen Text \| angesehen \|') { throw "Punkt fehlt:`n$text" }
        $erster = Get-Content -Raw -Encoding utf8 -LiteralPath $bericht
        if ($erster -notmatch 'Standards im Anhang \| offen') { throw "Ohne Übersicht muss G1 offen sein:`n$erster" }
        if ($erster -match 'Sichtungsliste ohne Punkt') { throw "Punkt ist vorhanden, wird aber als fehlend gemeldet" }
        Write-Utf8Datei $sichtung (($text -split "`n" | Where-Object { $_ -notmatch 'Anhang: Bilder' }) -join "`n")
        [void](Invoke-MiniSkript -Projekt $projekt -Skript "freigabe-pruefen.ps1" -Argumente $argumente)
        if ((Get-Content -Raw -Encoding utf8 -LiteralPath $bericht) -notmatch 'Sichtungsliste ohne Punkt \(Tor G5\): Anhang: Bilder gegen Text') { throw "Fehlender Punkt sperrt G8 nicht" }
    }
}
