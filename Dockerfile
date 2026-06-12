FROM python:3.12-slim

ENV PYTHONUNBUFFERED=1 \
    APP_PORT=8080 \
    APP_VERSION=local

WORKDIR /app
COPY app/ /app/

EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import os, sys, urllib.request; port=os.getenv('APP_PORT','8080'); urllib.request.urlopen(f'http://127.0.0.1:{port}/health', timeout=2).read()" || exit 1

CMD ["python", "server.py"]
