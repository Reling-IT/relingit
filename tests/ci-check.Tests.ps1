# Pester-Tests für scripts/ci-check.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Ausführen im Projektordner: Invoke-Pester -Path tests

Describe "ci-check.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Basis = Join-Path $TestDrive "ci-check"
    }

    It "läuft beim fehlerfreien Mini-Projekt ohne Befund durch" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-ok"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Erfolg $ergebnis "OK: \d+ HTML-Dateien"
    }

    It "meldet einen internen Link ohne Ziel-ID (fehlender Anker)" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-anker" -Geschichte "fehlender-anker.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Interner Story-Link hat kein Ziel: #kap-gibt-es-nicht"
    }

    It "meldet einen QR-Code über eine blob:-Adresse, die die Content-Security-Policy sperrt" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-qr"
        $adminJs = Join-Path $projekt "assets/js/admin.js"
        Add-Content -LiteralPath $adminJs -Encoding UTF8 -Value 'const alt = URL.createObjectURL(new Blob([qrCode], { type: "image/svg+xml" }));'
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "blob:-Adresse"
    }

    It "meldet eine doppelte ID" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-id" -Geschichte "doppelte-id.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Doppelte ID 'kap-eins' in story[\\/]current[\\/]fahrt-zum-kunden\.html"
        Assert-Enthaelt $ergebnis "Doppelte ID 'kap-eins' in source[\\/]fahrt-zum-kunden\.html"
    }

    It "meldet eine Sprungmarke der Startseite ohne Ziel in der Buchfassung" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-sprung"
        $indexPfad = Join-Path $projekt "index.html"
        $text = [System.IO.File]::ReadAllText($indexPfad)
        $text = $text.Replace("</body>", "<p><a href=`"lesen.html#kap-gibt-es-nicht`">Sprung</a></p></body>")
        [System.IO.File]::WriteAllText($indexPfad, $text, (New-Object System.Text.UTF8Encoding($false)))
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Sprungmarke in index\.html ohne Ziel in story/current/fahrt-zum-kunden\.html: lesen\.html#kap-gibt-es-nicht"
    }

    It "meldet eine fehlende Versionshistorien-Zeile zur Deckblatt-Version" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-zeile" -Geschichte "historie-zeile-fehlt.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Letzter Eintrag der Versionshistorie \(1\.01, 01\.11\.2026\) passt nicht zum Deckblatt \(1\.02, 07\.11\.2026\)"
        Assert-Enthaelt $ergebnis "Deckblatt-Version stimmt nicht mit letztem Historieneintrag überein"
    }

    It "meldet ein unpassendes Datum in der letzten Versionshistorien-Zeile" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-datum" -Geschichte "historie-datum-unpassend.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Deckblatt-Datum stimmt nicht mit letztem Historieneintrag überein"
    }

    It "meldet einen Anhang-Block ohne ID" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-anhang-id" -Geschichte "anhang-ohne-id.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Anhang: source/fahrt-zum-kunden\.html: Anhang-Block in Zeile \d+ \('Ohne Anker'\) ohne ID an section\.appendix oder an der ersten h2"
    }

    It "meldet eine Anhang-ID, die nicht dem Muster kap-<name> entspricht" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-anhang-muster" -Geschichte "anhang-ohne-id.html.fixture"
        foreach ($relativ in @("source/fahrt-zum-kunden.html", "story/current/fahrt-zum-kunden.html")) {
            $pfad = Join-Path $projekt $relativ
            $text = [System.IO.File]::ReadAllText($pfad)
            Write-Utf8Datei $pfad ($text.Replace('<section class="appendix">', '<section class="appendix" id="Anhang_1">'))
        }
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Anhang: source/fahrt-zum-kunden\.html: Anhang-Block in Zeile \d+ \('Ohne Anker'\): ID 'Anhang_1' entspricht nicht dem Muster"
    }

    It "meldet eine Versionshistorien-Zeile ohne lesbares Datum" {
        $projekt = New-MiniProjekt -Ziel "$script:Basis-unlesbar" -Geschichte "historie-zeile-unlesbar.html.fixture"
        $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
        Assert-Fehlschlag $ergebnis "Versionshistorie: 1 von 2 Zeilen ohne lesbare Version"
    }

    Context "Hinweiskarte der Startseite" {
        BeforeAll {
            function Set-Hinweiskarte([string]$Projekt, [string]$Fassung, [string]$Link) {
                $appPfad = Join-Path $Projekt "assets/js/app.js"
                $block = "const neuigkeiten = {`n  fassung: `"$Fassung`",`n  neu: {`n    link: `"$Link`",`n  },`n};`n"
                [System.IO.File]::AppendAllText($appPfad, $block, (New-Object System.Text.UTF8Encoding($false)))
            }
            # Karte mit frei wählbaren Zeilen im Abschnitt neu; -Davor und -Danach stehen
            # im selben Block vor bzw. hinter neu, -Vorspann vor dem ganzen Block.
            function Add-KarteMitZeilen([string]$Projekt, [string]$Neu, [string]$Davor = "", [string]$Danach = "", [string]$Vorspann = "") {
                $appPfad = Join-Path $Projekt "assets/js/app.js"
                $block = "$Vorspann`nconst neuigkeiten = {`n  fassung: `"v1.02`",`n$Davor`n  neu: {`n    teil: `"Test`",`n$Neu`n    linkText: `"Jetzt lesen`",`n  },`n$Danach`n};`n"
                [System.IO.File]::AppendAllText($appPfad, $block, (New-Object System.Text.UTF8Encoding($false)))
            }
        }

        It "läuft mit passender Fassung und vorhandenem Sprungziel ohne Hinweis durch" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-ok"
            Set-Hinweiskarte $projekt "v1.02" "lesen.html#kap-eins"
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Erfolg $ergebnis "OK: \d+ HTML-Dateien"
            if ($ergebnis.Ausgabe -match "Hinweis: Hinweiskarte") { throw "Unerwarteter Hinweis:`n$($ergebnis.Ausgabe)" }
        }

        It "meldet eine abweichende Fassung nur als Hinweis" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-fassung"
            Set-Hinweiskarte $projekt "v1.01" "lesen.html#kap-eins"
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Erfolg $ergebnis "Hinweis: Hinweiskarte in assets/js/app\.js hat Fassung v1\.01, die Version ist 1\.02"
        }

        It "meldet ein Sprungziel der Karte ohne Ziel in der Buchfassung" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-anker"
            Set-Hinweiskarte $projekt "v1.02" "lesen.html#kap-gibt-es-nicht"
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Fehlschlag $ergebnis "Sprungmarke der Hinweiskarte in assets/js/app\.js ohne Ziel in story/current/fahrt-zum-kunden\.html: lesen\.html#kap-gibt-es-nicht"
        }

        It "prüft das Sprungziel der Karte auch in einfachen Anführungszeichen" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-einfach"
            $appPfad = Join-Path $projekt "assets/js/app.js"
            $block = "const neuigkeiten = {`n  fassung: 'v1.02',`n  neu: {`n    link: 'lesen.html#kap-gibt-es-nicht',`n  },`n};`n"
            [System.IO.File]::AppendAllText($appPfad, $block, (New-Object System.Text.UTF8Encoding($false)))
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Fehlschlag $ergebnis "Sprungmarke der Hinweiskarte in assets/js/app\.js ohne Ziel"
        }

        It "meldet eine abweichende Fassung in einfachen Anführungszeichen als Hinweis" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-fassung-einfach"
            $appPfad = Join-Path $projekt "assets/js/app.js"
            $block = "const neuigkeiten = {`n  fassung: 'v1.01',`n  neu: {`n    link: 'lesen.html#kap-eins',`n  },`n};`n"
            [System.IO.File]::AppendAllText($appPfad, $block, (New-Object System.Text.UTF8Encoding($false)))
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Erfolg $ergebnis "Hinweis: Hinweiskarte in assets/js/app\.js hat Fassung v1\.01, die Version ist 1\.02"
        }

        It "meldet eine abweichende Fassung auch hinter einer auskommentierten fassung:" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-fassung-kommentar"
            $appPfad = Join-Path $projekt "assets/js/app.js"
            $block = "const neuigkeiten = {`n  // fassung: 'v1.02',`n  fassung: 'v1.01',`n  neu: {`n    link: 'lesen.html#kap-eins',`n  },`n};`n"
            [System.IO.File]::AppendAllText($appPfad, $block, (New-Object System.Text.UTF8Encoding($false)))
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Erfolg $ergebnis "Hinweis: Hinweiskarte in assets/js/app\.js hat Fassung v1\.01, die Version ist 1\.02"
        }

        It "meldet ein abweichendes link: der Karte: <fall>" -TestCases @(
            @{ fall = "fehlt"; neu = ''; meldung = "link: fehlt" }
            @{ fall = "nur auskommentiert (Zeile)"; neu = '    // link: "lesen.html#kap-eins",'; meldung = "link: fehlt" }
            @{ fall = "nur auskommentiert (Block)"; neu = "    /*`n    link: `"lesen.html#kap-eins`",`n    */"; meldung = "link: fehlt" }
            @{ fall = "nur als Text in einer Zeichenkette"; neu = '    zusatz: "a, link: b",'; meldung = "link: fehlt" }
            @{ fall = "nur in einem Unterobjekt"; neu = '    mehr: { link: "lesen.html#kap-eins" },'; meldung = "link: fehlt" }
            @{ fall = "Großschreibung"; neu = '    Link: "lesen.html#kap-eins",'; meldung = "link: fehlt" }
            @{ fall = "Leerzeichen vor dem Doppelpunkt"; neu = '    link : "lesen.html#kap-eins",'; meldung = "link: hat Leerzeichen vor dem Doppelpunkt" }
            @{ fall = "ohne Anführungszeichen"; neu = '    link: sprungziel,'; meldung = "link: steht nicht in Anführungszeichen: sprungziel" }
            @{ fall = "schräge Anführungszeichen"; neu = '    link: `lesen.html#kap-eins`,'; meldung = "link: steht nicht in Anführungszeichen" }
            @{ fall = "zusammengesetzter Wert"; neu = '    link: "lesen.html#" + sprungziel,'; meldung = "link: steht nicht in Anführungszeichen" }
            @{ fall = "andere Seite"; neu = '    link: "anhang.html#kap-eins",'; meldung = "link: verweist nicht auf lesen\.html#<Abschnitt>: anhang\.html#kap-eins" }
            @{ fall = "ohne Sprungmarke"; neu = "    link: 'lesen.html',"; meldung = "link: verweist nicht auf lesen\.html#<Abschnitt>: lesen\.html" }
            @{ fall = "leere Sprungmarke"; neu = '    link: "lesen.html#",'; meldung = "link: verweist nicht auf lesen\.html#<Abschnitt>: lesen\.html#" }
        ) {
            param($fall, $neu, $meldung)
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-link"
            Add-KarteMitZeilen $projekt $neu
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Fehlschlag $ergebnis "Hinweiskarte in assets/js/app\.js: $meldung"
            Assert-Enthaelt $ergebnis "CI-Prüfung mit 1 Fehler\(n\) abgebrochen"
        }

        It "meldet ein Sprungziel mit anderer Groß- und Kleinschreibung" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-schreibung"
            Set-Hinweiskarte $projekt "v1.02" "lesen.html#Kap-Eins"
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Fehlschlag $ergebnis "Sprungmarke der Hinweiskarte in assets/js/app\.js ohne Ziel in story/current/fahrt-zum-kunden\.html: lesen\.html#Kap-Eins"
        }

        It "meldet einen nicht lesbaren Block der Karte als Fehler: <fall>" -TestCases @(
            @{ fall = "let statt const"; block = "let neuigkeiten = {`n  neu: {`n    link: `"lesen.html#kap-eins`",`n  },`n};`n" }
            @{ fall = "in einer Zeile"; block = "const neuigkeiten = { neu: { link: `"lesen.html#kap-eins`" } };`n" }
            @{ fall = "von einem offenen Backtick verdeckt"; block = "const muster = /``/g;`nconst neuigkeiten = {`n  neu: {`n    link: `"lesen.html#kap-eins`",`n  },`n};`nconst ende = /``/g;`n" }
        ) {
            param($fall, $block)
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-unlesbar"
            [System.IO.File]::AppendAllText((Join-Path $projekt "assets/js/app.js"), $block, (New-Object System.Text.UTF8Encoding($false)))
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Fehlschlag $ergebnis "Hinweiskarte in assets/js/app\.js: Block 'const neuigkeiten = \{ \.\.\. \};' nicht lesbar"
        }

        It "meldet ein fehlendes link: auch, wenn eines außerhalb des Abschnitts neu steht" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-link-woanders"
            Add-KarteMitZeilen $projekt "" -Davor '  link: "lesen.html#kap-eins", vorher: { neu: { link: "lesen.html#kap-eins" } },' -Danach '  demnaechst: { neu: { link: "lesen.html#kap-eins" } },' -Vorspann 'const anderes = { neu: { link: "lesen.html#kap-eins" } };'
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Fehlschlag $ergebnis "Hinweiskarte in assets/js/app\.js: link: fehlt"
        }

        It "läuft bei gültigem link: ohne Befund durch: <fall>" -TestCases @(
            @{ fall = "doppelte Anführungszeichen"; neu = '    link: "lesen.html#kap-eins",' }
            @{ fall = "einfache Anführungszeichen"; neu = "    link: 'lesen.html#kap-eins'," }
            @{ fall = "ohne Leerzeichen nach dem Doppelpunkt"; neu = '    link:"lesen.html#kap-eins",' }
            @{ fall = "Kommentar hinter dem Wert"; neu = '    link: "lesen.html#kap-eins", // link : anderswo' }
            @{ fall = "abweichende Zeilen auskommentiert"; neu = "    // link : `"anhang.html`",`n    link: `"lesen.html#kap-eins`",`n    /* link: ohne */" }
        ) {
            param($fall, $neu)
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-link-ok"
            Add-KarteMitZeilen $projekt $neu
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Erfolg $ergebnis "OK: \d+ HTML-Dateien"
            if ($ergebnis.Ausgabe -match "Hinweiskarte") { throw "Unerwartete Meldung:`n$($ergebnis.Ausgabe)" }
        }

        It "wertet ein link: außerhalb des Abschnitts neu nicht als Fehler" {
            $projekt = New-MiniProjekt -Ziel "$script:Basis-karte-link-fremd"
            Add-KarteMitZeilen $projekt '    link: "lesen.html#kap-eins",' -Davor '  quelle: { link : "https://example.org/a" },' -Danach '  demnaechst: { link: "lesen.html#kap-gibt-es-nicht" },' -Vorspann "/*`nconst neuigkeiten = {`n  neu: { link: 'alt.html' },`n};`n*/`nconst anderes = { link: 5 };"
            $ergebnis = Invoke-MiniSkript -Projekt $projekt -Skript "ci-check.ps1"
            Assert-Erfolg $ergebnis "OK: \d+ HTML-Dateien"
            if ($ergebnis.Ausgabe -match "Hinweiskarte") { throw "Unerwartete Meldung:`n$($ergebnis.Ausgabe)" }
        }
    }
}
