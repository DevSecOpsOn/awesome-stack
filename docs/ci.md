# CI and quality gates

Every push to `main` and every pull request runs the `CI` workflow in
`.github/workflows/ci.yml`. The site in `site/` is deployed separately by
`.github/workflows/pages.yml`.

## Jobs

| Job | What it proves |
| --- | --- |
| `yaml` | Every stack entrypoint and workflow parses, indents consistently and has no duplicate mapping keys. |
| `stacks` | `scripts/prepare-runtime.sh` creates the git-ignored runtime files, then every stack renders with `docker compose config` **and** `docker stack config`. |
| `unit` | `scripts/validate_stacks.py` keeps detecting duplicates, broken YAML and missing `services`. |
| `shellcheck` | Shell scripts pass ShellCheck at warning severity (see `.shellcheckrc` for legacy exclusions). |
| `hadolint` | Dockerfiles pass Hadolint at error severity. |
| `actionlint` | Workflow files are syntactically valid and use known contexts. |
| `secrets` | Gitleaks scans the tree and uploads SARIF. `.gitleaksignore` only contains pre-existing findings. |
| `vulnerabilities` | Trivy scans IaC for HIGH/CRITICAL misconfigurations and the filesystem for vulnerable dependencies. |
| `dependency-review` | Pull requests that introduce vulnerable dependencies fail. |

A scheduled run (Mondays at 04:23 UTC) repeats the security jobs so new
advisories surface even when nobody commits.

## Run the gate locally

```sh
make lint
```

That target creates the runtime placeholders, renders every stack with both
engines and runs YAML/ShellCheck when the tools are installed. To run one piece:

```sh
python3 scripts/validate_stacks.py --all --compose --stack
./scripts/lint-yaml.sh
git ls-files '*.sh' | xargs shellcheck
docker run --rm -v "$PWD":/repo -w /repo hadolint/hadolint:v2.12.0-alpine \
  hadolint linkedin_recruiter/Dockerfile
```

## Rendering failures

`docker compose config` validates the Compose model; `docker stack config`
validates the Swarm model. They disagree on purpose:

- `docker stack config` rejects top-level `name:`.
- It only accepts `depends_on` as a list. Compose-only conditions such as
  `condition: service_healthy` cannot be expressed.
- Long `env_file` syntax (`required: false`) is also Compose-only.

Fix the stack when possible. If a file must keep Compose-only semantics, add a
precise entry to `scripts/ci-allowlist.json` with the reason. The `stacks` job
fails if the allowlist references a stack that no longer exists, so stale
exceptions cannot pile up.

`scripts/prepare-runtime.sh` exists because some files are referenced but must
never be committed: `webhookrelay/.env/*.env`, `traefik/letsencrypt/acme.json`,
`prometheus/config/prometheus-token` and `.env.stack`. The script creates empty
or placeholder files without overwriting real ones.

## Secrets

Gitleaks blocks new leaks. Known findings that predate the workflow live in
`.gitleaksignore` as line-precise fingerprints, so a new credential in the same
file is still reported. See `SECURITY.md` for the rotation checklist.

To regenerate the fingerprints after a deliberate change:

```sh
docker run --rm -v "$PWD":/repo -w /repo zricethezav/gitleaks:latest \
  detect --no-git --redact --report-format json --report-path /tmp/gl.json
jq -r '.[].Fingerprint' /tmp/gl.json | sort -u
```

## GitHub Pages

`pages.yml` builds `site/` and deploys the artifact with the official Pages
actions. One-time setup:

1. Repository **Settings → Pages → Build and deployment → Source**:
   **GitHub Actions**.
2. Push to `main` (or run the workflow manually).
3. The site is published at <https://devsecopson.github.io/awesome-stack/>.

The build runs `npm ci` against a committed lockfile and asserts that the
artifact is self-contained (no Tailwind CDN, CSS present, `.nojekyll` present).
