---
zweck: "Ergänzt beim Schreiben Wörter (wie die Vorschläge über einer Handytastatur), im Betrieb für den Twitch-Chat des Kinosaals; dazu Rechtschreibprüfung."
geraet: [pi]
abhaengigkeiten: []
daten:
  - "Pi: `{{umgebung:FEDERFLINK_DATEN}}/federflink.db` (gelernte Wörter und Wortfolgen, Profile, persönliches Wörterbuch)"
  - "Pi: Wörterbuch und Häufigkeitsliste im Abbild unter `/app/woerterbuecher` (lädt der Bau, nicht im Repo)"
sicherung:
  - "keine eigene: was Federflink gelernt hat, ist Zugabe; fehlt die Datenbank, legt Federflink eine neue an und lernt neu"
schluessel_orte:
  - "keine: Federflink braucht keinen Schlüssel und ist nur im Docker-Netz `verbund` erreichbar"
einrichten: einrichten.sh
stand: f16765f
---

# Federflink

## Zweck

Federflink ergänzt beim Schreiben das angefangene oder das nächste Wort, so wie die Vorschläge über der Tastatur eines
Telefons. Im Betrieb nutzt es der [[Kinosaal]] für die Eingabe im Twitch-Chat: Der Kinosaal fragt stellvertretend für
seine Seite und zeigt bis zu drei Wörter, der gewählte steht grau hinter dem Text. Übernommene Wörter lernt Federflink
dazu. Fassung {{fassung}}.

Auf dem Pi läuft nur das Backend als Container `federflink` aus `compose.pi.yml` im Klon `{{wurzel}}`, ohne
Sprachmodell (nur die schnellen Verfahren: Häufigkeitsliste und gelernte Wortfolgen, gemessen wenige Millisekunden je
Vorschlag). Es veröffentlicht keinen Port: Erreichbar ist es nur im Docker-Netz `verbund` unter `http://federflink:8500`,
in das auch der Kinosaal eingehängt ist. Das Netz legt jedes der beiden Projekte bei Bedarf selbst an.

## Was sie braucht

- Den Pi nach [[Grundlage Pi]] mit Docker und Zugang ins Internet beim Bau (Wörterbuch und Häufigkeitsliste kommen von
  GitHub, siehe `backend/tools/hole_woerterbuch.py`).
- Einen Ordner für die Datenbank auf einer lokalen Platte (`{{umgebung:FEDERFLINK_DATEN}}`, nie auf einem
  Netzlaufwerk: SQLite mit WAL).

## Neu einrichten

Frisch und aus der Sicherung sind gleich: Die Datenbank enthält nur Gelerntes; ohne sie beginnt Federflink neu.

### 1. Klon und Einstellungen

Das Ausrollen (`tools/ausrollen.sh` am Mac) legt den Klon unter `{{wurzel}}` an und schreibt dort die `.env` aus der
privaten Wahrheit (`FEDERFLINK_DATEN`).

Probe: `ls {{wurzel}}/compose.pi.yml {{wurzel}}/.env` zeigt beide Dateien.

### 2. Bauen und starten

Im Klon auf dem Pi `./einrichten.sh`: legt den Datenordner an, baut das Abbild (mit Wörterbuch) und startet den
Container im Netz `verbund`.

Probe: `docker exec federflink python -c "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8500/api/health').read())"`
zeigt `"status":"ok"`.

### 3. Im Kinosaal

Der Kinosaal bekommt `KINOSAAL_FEDERFLINK=http://federflink:8500` aus dem Verbund und hängt im selben Netz.

Probe: Im Kinosaal unten leuchtet die Lampe Federflink grün; tippt man im Twitch-Chat ein angefangenes Wort, erscheinen
Vorschläge über der Eingabe.

## Sicherung und Rückspielen

Nichts zu sichern. Geht die Datenbank verloren, startet Federflink mit einer leeren und lernt wieder dazu.

## Wenn etwas klemmt

- Keine Vorschläge, Lampe Federflink rot: `docker compose -f compose.pi.yml ps` im Klon; läuft der Container, ob beide im
  Netz hängen: `docker network inspect verbund` muss `federflink` und `kinosaal` nennen.
- Der Bau bricht beim Wörterbuch ab: GitHub war nicht erreichbar; später erneut `./einrichten.sh`.
