# Pester-Tests für assets/js/story-viewer.js: Anzeige „Abschnitt … von …“ (R82), Tastaturfokus und externe Links.
# Ausführen im Projektordner: Invoke-Pester -Path tests
# Der Viewer läuft in Node.js mit nachgebautem Fenster (tests/fixtures/lesefassung/abschnittsanzeige.js),
# ohne Browser und ohne Netz.

Describe "story-viewer.js (Abschnittsanzeige der Lesefassung)" {
    BeforeAll {
        $script:RepoRoot = Split-Path -Parent $PSScriptRoot
        if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw "Node.js wird für diesen Test benötigt." }

        function Assert-Abschnittsanzeige([string]$Fall) {
            $pruefer = Join-Path $script:RepoRoot "tests/fixtures/lesefassung/abschnittsanzeige.js"
            $viewer = Join-Path $script:RepoRoot "assets/js/story-viewer.js"
            $vorher = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try { $ausgabe = & node $pruefer $viewer $Fall 2>&1 } finally { $ErrorActionPreference = $vorher }
            if ($LASTEXITCODE -ne 0) { throw (($ausgabe | ForEach-Object { "$_" }) -join "`n") }
        }
    }

    It "nennt bei einem Sprung über das Inhaltsverzeichnis durchgehend den Abschnitt am Ziel" {
        Assert-Abschnittsanzeige "auswahl"
    }

    It "nennt bei einem Sprung über einen Link im Buch durchgehend den Abschnitt am Ziel" {
        Assert-Abschnittsanzeige "link"
    }

    It "nennt bei zwei schnellen Sprüngen das letzte Ziel" {
        Assert-Abschnittsanzeige "doppelt"
    }

    It "behält das Ziel, wenn während des Sprungs gezoomt wird" {
        Assert-Abschnittsanzeige "zoom"
    }

    It "folgt wieder der Leseposition, wenn der Leser während des Sprungs eingreift" {
        Assert-Abschnittsanzeige "eingriff"
    }

    It "folgt beim normalen Scrollen sofort der Leseposition, vor und nach einem Sprung" {
        Assert-Abschnittsanzeige "scrollen"
    }

    It "nennt nach dem Laden mit Sprungmarke den Abschnitt am Ziel" {
        Assert-Abschnittsanzeige "sprungmarke"
    }

    It "setzt den Tastaturfokus nach einem Sprung auf die Zielüberschrift, ohne den Sprung zu stören" {
        Assert-Abschnittsanzeige "fokus"
    }

    It "lässt den Fokus beim Durchblättern mit den Pfeiltasten in der Kapitelauswahl" {
        Assert-Abschnittsanzeige "pfeiltasten"
    }

    It "öffnet externe Links in einem neuen Tab mit noopener und lässt eigene Links unverändert" {
        Assert-Abschnittsanzeige "extern"
    }
}
