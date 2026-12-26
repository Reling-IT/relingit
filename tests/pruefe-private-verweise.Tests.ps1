# Pester-Tests für scripts/pruefe-private-verweise.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Absichtlich ohne Should (siehe TestHelfer.ps1): Die Prüfungen werfen selbst.
# Baut temporäre Repositories als "privaten Klon", "öffentliches Repository" und Arbeits-Repository.
# Kein Netzwerkzugriff.

Describe "pruefe-private-verweise.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Skript = Join-Path $script:RepoRoot "scripts/pruefe-private-verweise.ps1"
        function NeuesRepo([string]$Name) {
            $p = Join-Path $TestDrive $Name
            New-Item -ItemType Directory -Path $p -Force | Out-Null
            & git -C $p init -q
            & git -C $p config user.name Test
            & git -C $p config user.email test@example.invalid
            & git -C $p config commit.gpgsign false
            & git -C $p config core.autocrlf false
            & git -C $p commit -q --allow-empty -m $Name
            return $p
        }
        # Das Skript überspringt Kennungen, die nur aus Ziffern bestehen; der Test schlug dann zufällig fehl.
        # Leere Commits anlegen, bis die ersten sieben Zeichen sicher einen Buchstaben a bis f enthalten.
        function ShaMitBuchstabe([string]$Repo) {
            foreach ($versuch in 1..50) {
                $sha = (& git -C $Repo rev-parse HEAD).Trim()
                if ($sha.Substring(0, 7) -match "[a-f]") { return $sha }
                & git -C $Repo commit -q --allow-empty -m "Versuch $versuch"
            }
            throw "Nach 50 Versuchen keine Commit-Kennung mit Buchstaben a bis f in den ersten sieben Zeichen."
        }
        $script:Privat = NeuesRepo "privat"
        $script:Oeffentlich = NeuesRepo "oeffentlich"
        $script:Sha = ShaMitBuchstabe $script:Privat
        $script:ShaOeff = ShaMitBuchstabe $script:Oeffentlich
        $script:Arbeit = NeuesRepo "arbeit"
        function Lauf([hashtable]$Argumente) {
            $aus = & $script:Skript @Argumente 2>&1 3>$null
            [pscustomobject]@{ Code = $LASTEXITCODE; Text = ($aus -join "`n") }
        }
        function Pruefe([string[]]$Zeilen) { Lauf @{ PrivateKlone = @($script:Privat); Zeilen = $Zeilen } }
        function Erwarte($Ergebnis, [int]$Code, [string]$Muster) {
            if ($Ergebnis.Code -ne $Code) { throw "Exit $($Ergebnis.Code) statt $Code. Ausgabe:`n$($Ergebnis.Text)" }
            if ($Muster -and $Ergebnis.Text -notmatch $Muster) { throw "Ausgabe ohne '$Muster':`n$($Ergebnis.Text)" }
        }
    }

    It "meldet nichts bei Kurzverweis und bei einem Commit, der nur öffentlich existiert" {
        Erwarte (Pruefe @("Bericht in relingit-intern, berichte/2026-12-03-sitzung.md", "Head $($script:ShaOeff.Substring(0,7))")) 0 "geprüft gegen"
    }
    It "meldet PR-Kurzverweise in mehreren Formen" {
        Erwarte (Pruefe @("siehe relingit-agenten#1")) 1 "relingit-agenten#1"
        Erwarte (Pruefe @("relingit-intern PR #5")) 1 "PR #5"
    }
    It "meldet Pfade auf private PRs, Issues und Vergleiche, mit und ohne Host" {
        Erwarte (Pruefe @("https://github.com/Reling-IT/relingit-intern/pull/8")) 1 "relingit-intern/pull"
        Erwarte (Pruefe @("relingit-intern/issues/3")) 1 "issues"
        Erwarte (Pruefe @("relingit-agenten/compare/a...b")) 1 "compare"
    }
    It "meldet Commits aus dem privaten Klon, kurz, lang und in Großbuchstaben, je Zeile einmal" {
        Erwarte (Pruefe @("Head $($script:Sha.Substring(0,7))")) 1 "Commit"
        Erwarte (Pruefe @("Head $($script:Sha)")) 1 "Commit"
        $e = Pruefe @("Head $($script:Sha.Substring(0,7).ToUpperInvariant()) und $($script:Sha.Substring(0,7))")
        Erwarte $e 1 "\(1\)"
    }
    It "meldet keinen Verweis auf das öffentliche Repository" {
        Erwarte (Pruefe @("Reling-IT/relingit#65")) 0 ""
    }
    It "prüft vorgemerkte Änderungen und auch Zeilen, die mit ++ beginnen" {
        Write-Utf8Datei (Join-Path $script:Arbeit "bericht ä.md") "Kurzverweis`n++ relingit-intern#4`n"
        & git -C $script:Arbeit add -A
        $e = Lauf @{ Repo = $script:Arbeit; PrivateKlone = @($script:Privat) }
        Erwarte $e 1 "bericht ä\.md: \+\+ relingit-intern#4"
        & git -C $script:Arbeit commit -q -m bericht
        Erwarte (Lauf @{ Repo = $script:Arbeit; PrivateKlone = @($script:Privat) }) 0 "Keine vorgemerkten"
    }
    It "endet mit Exit 2 bei Fehlern und ohne Klone" {
        Erwarte (Lauf @{ Repo = (Join-Path $TestDrive "gibtsnicht"); PrivateKlone = @($script:Privat) }) 2 ""
        Erwarte (Lauf @{ PrivateKlone = @((Join-Path $TestDrive "fehlt")); Zeilen = @("x") }) 2 ""
        Erwarte (Lauf @{ PrivateKlone = @((Join-Path $TestDrive "fehlt")); Zeilen = @("relingit-intern#2"); OhneKlone = $true }) 1 "NICHT geprüft"
    }
}
