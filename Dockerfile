# Federflink im Betrieb (KINO-151): nur das Backend mit Wortergänzung und Rechtschreibung, ohne Sprachmodell, ohne
# Oberfläche. Das deutsche Wörterbuch und die Häufigkeitsliste lädt der Bau (sie stehen nicht im Repo).
FROM python:3.12-slim
WORKDIR /app
COPY version.json /app/version.json
COPY backend/pyproject.toml /app/backend/pyproject.toml
COPY backend/app /app/backend/app
COPY backend/tools /app/backend/tools
RUN pip install --no-cache-dir /app/backend
ENV FEDERFLINK_DATEN_DIR=/daten \
    FEDERFLINK_WOERTERBUCH_DIR=/app/woerterbuecher \
    PYTHONUNBUFFERED=1
RUN python /app/backend/tools/hole_woerterbuch.py
WORKDIR /app/backend
EXPOSE 8500
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8500/api/health', timeout=4)"
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8500"]
