import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from time import time


STARTED_AT = time()


class Handler(BaseHTTPRequestHandler):
    server_version = "RollbackDemo/1.0"

    def do_GET(self):
        if self.path == "/health":
            self.handle_health()
            return

        if self.path == "/version":
            self.respond(
                200,
                {
                    "app": "cicd-rollback-demo",
                    "version": os.getenv("APP_VERSION", "local"),
                    "color": os.getenv("DEPLOY_COLOR", "local"),
                },
            )
            return

        self.respond(
            200,
            {
                "message": "CI/CD rollback demo is running",
                "version": os.getenv("APP_VERSION", "local"),
                "color": os.getenv("DEPLOY_COLOR", "local"),
                "endpoints": ["/health", "/version"],
            },
        )

    def handle_health(self):
        if os.getenv("FORCE_HEALTH_FAIL", "0").lower() in {"1", "true", "yes"}:
            self.respond(
                503,
                {
                    "status": "unhealthy",
                    "reason": "FORCE_HEALTH_FAIL is enabled",
                    "version": os.getenv("APP_VERSION", "local"),
                    "color": os.getenv("DEPLOY_COLOR", "local"),
                },
            )
            return

        self.respond(
            200,
            {
                "status": "healthy",
                "version": os.getenv("APP_VERSION", "local"),
                "color": os.getenv("DEPLOY_COLOR", "local"),
                "uptime_seconds": int(time() - STARTED_AT),
            },
        )

    def respond(self, status, body):
        payload = json.dumps(body).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def log_message(self, fmt, *args):
        print("%s - %s" % (self.address_string(), fmt % args), flush=True)


def main():
    port = int(os.getenv("APP_PORT", "8080"))
    server = ThreadingHTTPServer(("0.0.0.0", port), Handler)
    print(f"Starting rollback demo on port {port}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
