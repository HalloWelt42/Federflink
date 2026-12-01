#!/usr/bin/env bash
# Einrichten von Federflink im Betrieb (KINO-151). Schritte und Proben der Neueinrichtung stehen in docs/handbuch.md.
#
#   ./einrichten.sh                                       im Klon auf dem Pi: legt den Datenordner (FEDERFLINK_DATEN,
#                                                         Vorgabe /mnt/data/federflink) an, baut und startet
#                                                         (compose.pi.yml, mit dem Docker-Netz "verbund"), wartet, bis es
#                                                         antwortet
#   ./einrichten.sh --probe --ziel DIR --port-versatz N   Probelauf des Handbuchs: aus DIR, Daten in DIR/daten, Port
#                                                         8500 + N nur an 127.0.0.1 (deploy/probelauf.compose.yml)
#   ./einrichten.sh --probe --ziel DIR --abbauen          entfernt Container, Netz und das gebaute Abbild des Probelaufs
set -euo pipefail
HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WARTEN_S=300
PORT=8500

# wartet, bis /api/health antwortet; im Betrieb im Container (kein Port nach außen), im Probelauf am Port
warten() {
  local wie="$1" i
  for ((i = 0; i < WARTEN_S; i += 3)); do
    if [ "$wie" = "container" ]; then
      docker exec federflink python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$PORT/api/health', timeout=4)" \
        >/dev/null 2>&1 && return 0
    else
      curl -fsS -m 4 "$wie" >/dev/null 2>&1 && return 0
    fi
    sleep 3
  done
  return 1
}

einrichten() {
  # die .env neben compose.pi.yml schreibt das Ausrollen aus der privaten Wahrheit (handbuch ziel federflink --env)
  if [ -f "$HIER/.env" ]; then set -a; . "$HIER/.env"; set +a; fi
  local daten="${FEDERFLINK_DATEN:-/mnt/data/federflink}"
  mkdir -p "$daten"
  cd "$HIER"
  FEDERFLINK_DATEN="$daten" docker compose -f compose.pi.yml up -d --build
  if warten container; then
    echo "Federflink läuft: im Docker-Netz verbund unter http://federflink:$PORT, Daten in $daten (docker compose -f compose.pi.yml ps)"
  else
    echo "Federflink antwortet nach ${WARTEN_S} s nicht (docker compose -f compose.pi.yml logs federflink)" >&2
    exit 1
  fi
}

probe() {
  local ziel="" versatz="" abbauen=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --ziel) ziel="$2"; shift 2 ;;
      --port-versatz) versatz="$2"; shift 2 ;;
      --abbauen) abbauen=1; shift ;;
      *) echo "Unbekannt: $1" >&2; exit 2 ;;
    esac
  done
  [ -n "$ziel" ] || { echo "--ziel fehlt" >&2; exit 2; }
  cd "$ziel"
  export FEDERFLINK_DATEN="$ziel/daten" PROBE_PORT="$((PORT + ${versatz:-0}))"
  if [ "$abbauen" = 1 ]; then
    docker compose -f deploy/probelauf.compose.yml down -v --rmi local --remove-orphans
    return
  fi
  [ -n "$versatz" ] || { echo "--port-versatz fehlt" >&2; exit 2; }
  mkdir -p "$FEDERFLINK_DATEN"
  docker compose -f deploy/probelauf.compose.yml up -d --build
  local adresse="http://127.0.0.1:$PROBE_PORT/api/health"
  warten "$adresse" || { echo "Federflink antwortet im Probelauf nicht ($adresse)" >&2; exit 1; }
  echo "ANTWORTET $adresse"
}

if [ "${1:-}" = "--probe" ]; then
  shift
  probe "$@"
else
  einrichten
fi
