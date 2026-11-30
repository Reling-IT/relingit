# Wegwerf-Test für die Gegenprobe R80: muss die CI rot machen; wird per Revert entfernt.
Describe "Gegenprobe R80" {
    It "schlägt absichtlich fehl" { throw "Absichtlich rot (Gegenprobe R80)" }
}
