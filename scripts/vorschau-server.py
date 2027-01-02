"""Webserver für die Sichtung am Handy, gestartet von scripts/vorschau.ps1 -WlanAdresse.

Liefert nur die Dateien, die beim Start im Ordner liegen: keine Ordnerlisten, kein
Pfad nach außen, keine Punktdateien. Setzt die Kopfzeilen aus der .htaccess des
Ordners und beantwortet Teilabrufe (Ton und Video in Safari). Lauscht nur auf einer
privaten IPv4-Adresse, beantwortet nur Anfragen an genau diese Adresse, startet nur
mit abgeschalteter Supabase-Konfiguration und endet nach der angegebenen Zeit.

Aufruf: python scripts/vorschau-server.py ORDNER ADRESSE PORT MINUTEN
"""
import ipaddress
import mimetypes
import os
import re
import sys
import threading
from email.utils import formatdate
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import quote, unquote

if len(sys.argv) != 5:
    sys.exit("Aufruf: python scripts/vorschau-server.py ORDNER ADRESSE PORT MINUTEN")
wurzel, adresse, port, minuten = Path(sys.argv[1]).resolve(), sys.argv[2], int(sys.argv[3]), float(sys.argv[4])

# Dieselbe Regel wie in vorschau.ps1. is_private aus ipaddress wäre zu weit (enthält 0.0.0.0).
erlaubt = [ipaddress.ip_network(n) for n in ("127.0.0.1/32", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")]
try:
    zulaessig = any(ipaddress.IPv4Address(adresse) in netz for netz in erlaubt)
except ValueError:
    zulaessig = False
if not zulaessig:
    sys.exit("Nur 127.0.0.1 oder eine private IPv4-Adresse, nie 0.0.0.0 oder eine öffentliche Adresse.")

# Feste Liste beim Start: Was nicht darin steht, gibt es nicht.
dateien = {}
for p in wurzel.rglob("*"):
    relativ = p.relative_to(wurzel)
    if p.is_file() and p.resolve().is_relative_to(wurzel) and not any(t.startswith(".") for t in relativ.parts):
        dateien["/" + relativ.as_posix()] = p

konfiguration = dateien.get("/assets/js/supabase-config.js")
if not konfiguration or 'url: "", publishableKey: ""' not in konfiguration.read_text("utf-8"):
    sys.exit("Supabase ist in diesem Ordner nicht abgeschaltet. Bitte über scripts/vorschau.ps1 starten.")

# HSTS gilt nur mit HTTPS und bleibt weg, ebenso die Umleitung auf HTTPS.
htaccess = wurzel / ".htaccess"
kopfzeilen = [(n, w) for n, w in re.findall(r'^\s*Header always set (\S+) "(.*)"',
                                            htaccess.read_text("utf-8") if htaccess.is_file() else "", re.M)
              if n != "Strict-Transport-Security"]
if not kopfzeilen:
    sys.exit("Keine Kopfzeilen in der .htaccess gefunden; die Vorschau entspräche nicht der Website.")

typen = {".js": "text/javascript", ".css": "text/css", ".json": "application/json", ".svg": "image/svg+xml",
         ".woff2": "font/woff2", ".mp3": "audio/mpeg", ".mp4": "video/mp4", ".xml": "application/xml"}


class Antwort(BaseHTTPRequestHandler):
    protocol_version, server_version, sys_version = "HTTP/1.1", "Vorschau", ""
    timeout = 30

    def ohne_inhalt(self, status, *kopf):
        self.send_response(status)
        for name, wert in kopf:
            self.send_header(name, wert)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self):
        # Fremder Hostname: Schutz davor, dass eine Website im Browser diese Adresse unter eigenem Namen abruft.
        if self.headers.get("Host") != f"{adresse}:{port}":
            return self.ohne_inhalt(404)
        pfad = unquote(re.split(r"[?#]", self.path, maxsplit=1)[0])
        if pfad.endswith("/"):
            pfad += "index.html"
        elif pfad + "/index.html" in dateien:
            return self.ohne_inhalt(301, ("Location", quote(pfad) + "/"))
        datei = dateien.get(pfad)
        if not datei:
            return self.ohne_inhalt(404)
        groesse = datei.stat().st_size
        von, bis, status = 0, groesse - 1, 200
        m = re.fullmatch(r"bytes=([0-9]{0,15})-([0-9]{0,15})", self.headers.get("Range", ""))
        if m and any(m.groups()):
            if m[1]:
                von, bis = int(m[1]), min(int(m[2] or bis), bis)
            else:
                von = max(0, groesse - int(m[2]))
            if von > bis:
                return self.ohne_inhalt(416, ("Content-Range", f"bytes */{groesse}"))
            status = 206
        self.send_response(status)
        if status == 206:
            self.send_header("Content-Range", f"bytes {von}-{bis}/{groesse}")
        typ = typen.get(datei.suffix) or mimetypes.guess_type(datei.name)[0] or "application/octet-stream"
        if typ.startswith("text/") or typ == "application/xml":
            typ += "; charset=utf-8"
        self.send_header("Content-Type", typ)
        self.send_header("Content-Length", str(bis - von + 1))
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Last-Modified", formatdate(datei.stat().st_mtime, usegmt=True))
        self.end_headers()
        if self.command == "HEAD":
            return
        try:
            with datei.open("rb") as f:
                f.seek(von)
                rest = bis - von + 1
                while rest > 0 and (stueck := f.read(min(65536, rest))):
                    self.wfile.write(stueck)
                    rest -= len(stueck)
        except (ConnectionError, TimeoutError):
            self.close_connection = True

    do_HEAD = do_GET

    def end_headers(self):
        for name, wert in kopfzeilen:
            self.send_header(name, wert)
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, *args):
        pass


class Server(ThreadingHTTPServer):
    daemon_threads = True
    # Unter Windows könnten sich sonst zwei Server denselben Port teilen.
    allow_reuse_address = os.name != "nt"

    def handle_error(self, request, client_address):
        pass  # Abgebrochene Verbindungen des Handys sind kein Fehler.


try:
    server = Server((adresse, port), Antwort)
except OSError as fehler:
    sys.exit(f"Server startet nicht: {fehler}")
uhr = threading.Timer(minuten * 60, server.shutdown)
uhr.daemon = True
uhr.start()
try:
    server.serve_forever()
except KeyboardInterrupt:
    pass
server.server_close()
