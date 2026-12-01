#!/usr/bin/env bash
# Federflink auf den Pi ausrollen (KINO-151): committeter Stand per git archive in den Klon unter der Wurzel aus der
# privaten Wahrheit, dort die .env (handbuch ziel federflink --env), dann einrichten.sh. Vorher die Freigabe des
# Handbuchs (Seite, Probelauf, Bauen).
set -euo pipefail
# >>> handbuch: vorher Seite, Einrichtungsskript, Probelauf und Bau des Handbuchs (eingesetzt von "handbuch einbinden")
handbuch_befehl="$(command -v handbuch || true)"
[ -n "$handbuch_befehl" ] || handbuch_befehl="$HOME/.local/bin/handbuch"
if [ ! -x "$handbuch_befehl" ]; then
  echo "Abbruch: das Werkzeug handbuch fehlt (Handbuch, Grundlage Mac)" >&2
  exit 1
fi
"$handbuch_befehl" freigabe "$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)" || {
  echo "Abbruch: das Handbuch ist nicht in Ordnung, nichts ausgerollt" >&2
  exit 1
}
# <<< handbuch
cd "$(dirname "${BASH_SOURCE[0]}")/.."
[ -z "$(git status --porcelain)" ] || { echo "Abbruch: erst committen" >&2; exit 1; }
handbuch freigabe . || { echo "Abbruch: Freigabe des Handbuchs fehlt (handbuch freigabe .)" >&2; exit 1; }
rechner="$(handbuch ziel federflink rechner)"
wurzel="$(handbuch ziel federflink wurzel)"
[ -n "$rechner" ] && [ -n "$wurzel" ] || { echo "Abbruch: kein Ziel in der privaten Wahrheit (handbuch ziel federflink)" >&2; exit 1; }
echo "Federflink $(git describe --always) nach $rechner:$wurzel"
ssh "$rechner" "mkdir -p '$wurzel'"
git archive --format=tar HEAD | ssh "$rechner" "tar -x -C '$wurzel'"
handbuch ziel federflink --env | ssh "$rechner" "cat > '$wurzel/.env'"
ssh "$rechner" "cd '$wurzel' && ./einrichten.sh"
echo "Ausgerollt: Federflink im Docker-Netz verbund auf $rechner"
