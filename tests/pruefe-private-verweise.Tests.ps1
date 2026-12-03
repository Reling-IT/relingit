# Pester-Tests für scripts/pruefe-private-verweise.ps1 (Zielversion Pester 5, läuft auch mit Pester 3.4).
# Baut ein temporäres Repository als "privaten Klon". Kein Netzwerkzugriff.

Describe "pruefe-private-verweise.ps1" {
    BeforeAll {
        . (Join-Path $PSScriptRoot "TestHelfer.ps1")
        $script:Skript = Join-Path $script:RepoRoot "scripts/pruefe-private-verweise.ps1"
        $script:Privat = Join-Path $TestDrive "privat"
        New-Item -ItemType Directory -Path $script:Privat -Force | Out-Null
        & git -C $script:Privat init -q
        & git -C $script:Privat -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false commit -q --allow-empty -m eins
        $script:Sha = (& git -C $script:Privat rev-parse HEAD).Trim()
        function Pruefe([string[]]$Zeilen) {
            $aus = & $script:Skript -PrivateKlone @($script:Privat) -PrivateNamen @("relingit-intern", "relingit-agenten") -Zeilen $Zeilen 3>$null
            [pscustomobject]@{ Code = $LASTEXITCODE; Text = ($aus -join "`n") }
        }
    }

    It "meldet nichts bei Kurzverweis und öffentlichem Commit" {
        $e = Pruefe @("Bericht in relingit-intern, berichte/2026-12-03-sitzung.md", "main c4b697d")
        $e.Code | Should Be 0
    }
    It "meldet PR-Kurzverweise" {
        $e = Pruefe @("siehe relingit-agenten#1")
        $e.Code | Should Be 1
        $e.Text | Should Match "relingit-agenten#1"
    }
    It "meldet GitHub-Links auf private PRs" {
        (Pruefe @("https://github.com/Reling-IT/relingit-intern/pull/8")).Code | Should Be 1
    }
    It "meldet Commits aus dem privaten Klon, kurz und lang" {
        (Pruefe @("Head $($script:Sha.Substring(0,7))")).Code | Should Be 1
        (Pruefe @("Head $($script:Sha)")).Code | Should Be 1
    }
    It "meldet keinen Verweis auf das öffentliche Repository" {
        (Pruefe @("Reling-IT/relingit#65")).Code | Should Be 0
    }
}
