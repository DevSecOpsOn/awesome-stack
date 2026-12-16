# OpenHands Agent Canvas

The deployment separates the static Canvas frontend from the stateful Agent Server and Automation backend. Both services share the pinned `ghcr.io/openhands/agent-canvas` image but have different commands and routes.

The frontend reverse-proxies `/api`, `/sockets`, `/server_info`, health, and documentation paths to `http://openhands-backend:8000` over the shared Compose network. Browser requests stay on the Canvas origin, so no manual backend URL, public backend route, or cross-origin browser request is required for the normal connection.

## Configure

1. Copy `.env.example` to `.env` and replace every `CHANGE_ME` secret.
2. `OPENHANDS_FRONTEND_URL` defaults to `http://openhands.docker.local`. Keep it aligned with the Canvas origin; same-origin proxy access does not use CORS.
3. Run `make update-hosts`, then `docker compose -f openhands/openhands.yaml up -d`.

Open `http://openhands.docker.local/canvas`. Enter the `OPENHANDS_BACKEND_API_KEY` value if Canvas asks for authentication. The backend key is not an LLM-provider key. Do not add a remote backend: the Compose frontend is already connected to its backend.

For the normal same-origin connection, CORS is not involved. The optional `OH_ALLOW_CORS_ORIGINS_0` and `AUTOMATION_CORS_ORIGINS` settings support explicit internal API clients only. Never use a wildcard origin for credentialed requests. The Compose file intentionally provides no public backend router; use the frontend proxy. Development credential defaults are for local use only and must all be replaced for any shared or production deployment.

The backend health check requires `/server_info` to return a semantic version of at least `1.64.0`, matching the Canvas compatibility requirement. Keep the backend at one replica because its state is stored in the local `openhands_data` volume.

## Troubleshooting: invalid version from `/server_info`

Symptom: Canvas reports that it cannot determine the backend version even though both containers are healthy.

Diagnosis: direct browser access to a separate backend origin can fail CORS preflight even when `/server_info` works between containers. Canvas can surface that network rejection as an invalid-version error.

Fix: use the current same-origin proxy configuration and recreate the services. Do not enter `http://openhands-backend:8000` in Canvas; that hostname resolves only between containers, not in the browser.

Verification:

```sh
curl -s http://openhands.docker.local/server_info
curl -o /dev/null -w '%{http_code}\n' http://openhands.docker.local/api/settings
```

The first response must be JSON containing `"version":"1.64.0"` or newer. The protected API response should be HTTP 401 without a key, proving the request reached the backend rather than the SPA fallback. If Canvas stored an obsolete remote-backend configuration, remove it under **Manage Backends**, reload Canvas, and use the local same-origin backend.

Official references: [Agent Canvas setup](https://docs.openhands.dev/openhands/usage/agent-canvas/setup) and [troubleshooting](https://docs.openhands.dev/openhands/usage/agent-canvas/troubleshooting).
