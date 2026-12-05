# Security policy

## Reporting a vulnerability

Do not open a public issue for a credential leak or an exploitable
misconfiguration. Use GitHub's private vulnerability reporting:

<https://github.com/DevSecOpsOn/awesome-stack/security/advisories/new>

Include the affected stack, the file and line, and the impact. Expect an
acknowledgement within 72 hours.

## What CI enforces

- **Gitleaks** scans the working tree for credentials and blocks new findings.
- **Trivy** scans IaC (compose files, Dockerfiles) for HIGH/CRITICAL
  misconfigurations and the filesystem for vulnerable dependencies.
- **Hadolint** rejects Dockerfile errors, including running as root.
- **Dependency review** blocks pull requests that add vulnerable dependencies.

`.gitleaksignore` contains line-precise fingerprints for findings that predate
the workflow. It is an acceptance of existing risk, not a clean bill of health.

## Known pre-existing findings

These values were committed before secret scanning existed. They are accepted
by `.gitleaksignore` so the scan can focus on new leaks, but they must be
rotated before any real deployment. Values are deliberately not reproduced here.

| Location | What it is | Required action |
| --- | --- | --- |
| `activepieces/activepieces.yaml` | Hard-coded worker JWT used by both services | Generate a new `AP_WORKER_TOKEN`, inject it from the environment or a secret, rotate the old one. |
| `droneci/.env/*.env` | Example Drone RPC and cookie secrets | Replace with locally generated values (`openssl rand -hex 16`); rotate if the file was ever deployed as-is. |
| `elfk/configs/kibana.yml` | Kibana encrypted-saved-objects and reporting keys | Treat as a dev-only key. Replace with environment-specific keys before exposing Kibana. |
| `gogs/configs/app.ini` | Gogs `SECRET_KEY` | Replace with a random value; changing it invalidates sessions only. |
| `vault/config/vault.hcl` | Consul ACL token for Vault storage | Rotate in Consul, then update the file (or move to a mounted secret). |
| `prometheus/config/scrape_config.yml` | Consul ACL token for service discovery | Rotate with the Consul token above. |
| `harbor/configs/registry/root.key` | Self-signed registry TLS key committed with its certificate | Demo material only. Generate a real certificate before exposing the registry; never reuse this key. |
| `concourse/scripts/*/**_key` | Local Concourse keys (git-ignored, present on developer machines) | Delete with `make remove-stack STACKS=concourse` cleanup or `git clean -Xf concourse/scripts`; never commit. |
| `traefik/letsencrypt/acme.json` | ACME account and certificate material | No longer tracked; regenerate with Traefik. |
| `prometheus/config/prometheus-token` | Vault service token | No longer tracked; inject a fresh token. |

## Rotation checklist

1. Rotate the credential at its source (Vault, Consul, Drone, Gogs, Activepieces,
   Kibana, registry).
2. Update the local git-ignored file (`make runtime-files` creates the shape).
3. Remove the fingerprint from `.gitleaksignore` once the value is gone.
4. If the value ever reached a public branch, assume it is compromised even
   after rotation.

## Purging history

Rotation is mandatory; history rewriting only reduces exposure.

```sh
# Install git-filter-repo, then rewrite the affected paths.
git filter-repo --path traefik/letsencrypt/acme.json \
                 --path prometheus/config/prometheus-token --invert-paths
```

Coordinate with every clone before force-pushing a rewritten `main`.

## Scope

This repository is a catalog of reference deployments. It is not a hosted
service: resource limits, TLS termination, backups and host hardening are the
operator's responsibility. The CI gate proves that files render and that
obvious credential leaks are caught; it does not prove a stack is safe to expose
to the internet.
