# Awesome Stack

[![pre-commit](https://img.shields.io/badge/pre--commit-enabled-brightgreen?logo=pre-commit)](https://github.com/pre-commit/pre-commit)
[![CI](https://github.com/DevSecOpsOn/awesome-stack/actions/workflows/ci.yml/badge.svg)](https://github.com/DevSecOpsOn/awesome-stack/actions/workflows/ci.yml)
[![Pages](https://github.com/DevSecOpsOn/awesome-stack/actions/workflows/pages.yml/badge.svg)](https://devsecopson.github.io/awesome-stack/)

> A curated list of Docker Stack ready to use
>
> **Live catalog:** <https://devsecopson.github.io/awesome-stack/>

# Motivation

Awesome-stack follows the [awesome-compose](https://github.com/docker/awesome-compose) concept but focus on `docker swarm` and `docker stack` instead of _docker-compose_.

Main goal is to have a closer **cluster concept** for DevOps, DevSecOps, SRE and other teams.

## Pre-requisites

Make sure you have docker and docker desktop installed

1. [Docker Desktop](https://docs.docker.com/get-started/get-docker/) - Docker is an open platform for developing, shipping, and running applications.

* Once you have met all above requisites move forward to documentation section

### Documentation

---

- [Setup](docs/setup.md) - How to setup and prepare your local environment with necessary tools
- [Deploying](docs/deploy.md) - How to deploy awesome-stacks in a simple way via `make deploy` or `make devops`
- [Encrypting](docs/age.md) - How to encrypt sensitive data e.g: passwords, tokens, secrets with age tool
- [CI and quality gates](docs/ci.md) - What runs on every pull request and how to reproduce it locally
- [Security policy](SECURITY.md) - How to report issues and rotate pre-existing credentials


### Docker Stack applications with multiple integrated services

---

- [atuin](atuin) - Sync, search and backup shell history with Atuin.
- [autoxpose](autoxpose) - Automatic DNS and reverse proxy configuration for Docker containers via labels.
- [beszel](beszel) - A modern, lightweight infrastructure monitoring and observability platform.
- [consul](consul) - is a service networking solution that enables teams to manage secure network connectivity between services, across on-prem, hybrid cloud, and multi-cloud environments and runtimes.
- [db = adminer + mysql + postgres](db) - Adminer, MySQL database and PostgreSQL database stack
- [dozzle](dozzle) - Real-time log viewer for Docker containers.
- [droneci + postgres](droneci) - Drone is a self-service Continuous Integration platform for busy development teams.
- [flask](flask) -  is an extension for Flask that adds support for quickly building REST APIs with huge flexibility around the JSONAPI 1.0 specification.
- [fluentbit](fluentbit) - Fluent Bit is a super fast, lightweight, and highly scalable logging, metrics, and traces processor and forwarder. It is the preferred choice for cloud and containerized environments.
- [gitea + postgres](gitea) - easiest, fastest, and most painless way of setting up a self-hosted Git service.
- [gitness/harness + postgres](harness) - all-in-one platform that integrates source code management, CI/CD pipelines, hosted development environments, and artifact management.
- [gocd + postgres](gocd) - an open-source Continuous Integration and Continuous Delivery system.
- [gogs + postgres](gogs) - Gogs is a painless self-hosted Git service.
- [haproxy](haproxy) - Fast and reliable load balancing for UDP, QUIC, and TCP/HTTP traffic with one powerful solution.
- [jenkins](jenkins) - open source automation server which can be used to automate all sorts of tasks related to building, testing, and delivering or deploying software
- [kamal](kamal) - Deploy web apps anywhere from bare metal to cloud VMs using Docker with zero downtime. A modern deployment tool from 37signals.
- [localstack](localstack) - a cloud service emulator that runs in a single container on your laptop or in your CI environment.
- [mongodb](mongodb) - a source-available, cross-platform, document-oriented database program. Classified as a NoSQL database product
- [nginx](nginx) - HTTP web server, reverse proxy, content cache, load balancer, TCP/UDP proxy server, and mail proxy server.
- [ngrok](ngrok) - ngrok is your app's front door. ngrok is a globally distributed
reverse proxy
 that secures, protects and accelerates your applications and network services, no matter where you run them. ngrok supports delivering HTTP, TLS or TCP-based applications.
- [openstack](openstack) - OpenStack is a set of software components that provide common services for cloud infrastructure.
- [opentelemetry](opentelemetry) - OpenTelemetry is a collection of tools, APIs, and SDKs. You can use it to instrument, generate, collect, and export telemetry data (metrics, logs, and traces) to help you analyze your software's performance and behavior.
- [passbolt](passbolt) - Passbolt is a free and open source password manager that allows team members to store and share credentials securely.
- [portainer](portainer) - Effortless Container Management for Kubernetes, Docker and Podman · Portainer is a universal container management platform.
- [prometheus + grafana stack](prometheus) - An open-source monitoring system with a dimensional data model, flexible query language, efficient time series database and modern alerting approach.
- [redis](redis) - Redis is an in-memory data store used by millions of developers as a cache, vector database, document database, streaming engine, and message broker.
- [runatlantis + redis](runatlantis) - Atlantis Terraform Pull Request Automation Running Terraform Workflows with Ease
- [sablier](sablier) - Sablier is a free and open-source software that scales your workloads on demand.
- [teamcity + postgres](teamcity) - powerful Continuous Integration and Deployment tool for Developers and DevOps Engineers.
- [traefik](traefik) - Cloud-native, GitOps-driven API runtime solutions for demanding DevOps and Platform Engineers with diverse use-cases, environments, and deployment models.
- [vault + consul](vault) - Secure, store, and tightly control access to tokens, passwords, certificates, encryption keys for protecting secrets, and other sensitive data using a UI, CLI, or HTTP API.
- [watchtower](watchtower) - Watchtower is an application that will monitor your running Docker containers and watch for changes to the images that those containers were originally started from.
`- [keycloak] - Secure, highly scalable Identity and Access Management solution.
`- [inngest] - Event-driven serverless framework for background functions.
- [webhookrelay](webhookrelay) - Webhook Relay is a secure tunneling solution that provides: Webhook Forwarding &Bidirectional Tunnelling.

### Docker Stack single service (non integrated)

- [haproxy](haproxy)
- [linkerd](linkerd)
- [localstack](localstack)
- [mirofish](mirofish) - Swarm-intelligence simulation engine that builds a parallel digital world from seed material and predicts outcomes with LLM agents.
- [nginx](nginx)
- [mongodb](mongodb)
- [traefik](traefik)
- [watchtower](watchtower)

### Getting started

Run below command to setup your local environment with docker swarm cluster, docker network, docker secret and deploy essential stack(s).

```sh
make setup
```

For DevOps/DevSecOps/SRE tools run bellow command to deploy all stacks defined in `DEVOPS` variable.

```sh
make devsecops
```

---

### Work in progress

Below stack list still working progress mode.

- [concourse](concurse) - Centered around the simple mechanics of resources, tasks, and jobs, Concourse delivers a versatile approach to automation that excels at CI/CD.
- [elastic + logstash + filebeat + kibana](elfk) - The open source platform that powers search, observability, security, and more ...
- [linkerd](linkerd) - is a service mesh for Kubernetes. It makes running services easier and safer by giving you runtime debugging, observability, reliability, and security.

### Multi-engine support (Docker / Kiri / Podman)

The same Makefile drives three container engines. The engine is auto-detected
from the active Docker context and can be forced with `ENGINE=...`.

```sh
make engines                 # show detected engine and capabilities
make setup                   # prepare + deploy essential stacks
make ENGINE=docker devsecops # Docker Swarm: stack deploy + overlay networks
make ENGINE=kiri devsecops   # Kiri: Compose only (no Swarm/overlay)
make ENGINE=podman devsecops # Podman: Compose only (no Swarm/overlay)
make kiri                    # shortcut for ENGINE=kiri devsecops
make podman                  # shortcut for ENGINE=podman devsecops
```

Notes:

- Docker keeps the full Swarm flow: overlay networks, `docker stack deploy`,
  Swarm secrets and the routing mesh.
- Kiri and Podman run the same stacks through Compose. They do not support
  Docker Swarm or overlay networks, so the Makefile creates `bridge` networks
  instead and injects secrets through `.env.stack` (generated by `make secrets`,
  git-ignored, mode 600).
- Traefik routing labels are mirrored from `deploy.labels` to the service-level
  `labels` (all Traefik labels except the `traefik.swarm.*` ones), so the
  Docker provider in Kiri/Podman discovers and routes services without Swarm.
- Stacks that need the Engine API (e.g. `watchtower`) mount
  `${DOCKER_SOCK_PATH}`. The Makefile resolves it per engine — Docker uses
  `/var/run/docker.sock`, Kiri uses its own context socket
  (`~/.kiri/run/docker.sock` on macOS, `/run/kiri/docker.sock` on Linux) — and
  exports it to `docker compose`/`docker stack deploy`. Override it with
  `DOCKER_SOCK_PATH=...` when you use a custom `KIRI_SOCKET` or rootless Docker.
- Stacks that declare Swarm external secrets (`gogs`, `prometheus`) are skipped
  with a warning on Compose engines until their secrets become file-based.
- `make deploy STACKS="dozzle grafana"` targets a subset; `PRUNE_VOLUMES=1`
  opts into global volume pruning on `make remove-stack`.

### CI and security gates

Every push to `main` and every pull request must pass the `CI` workflow:

- YAML lint with duplicate-key detection across every stack entrypoint.
- `docker compose config` **and** `docker stack config` rendering for all stacks.
- ShellCheck, Hadolint and actionlint.
- Gitleaks secret scan and Trivy IaC/dependency scan, with SARIF uploaded to
  GitHub code scanning.
- A weekly scheduled rescan so new advisories surface without a commit.

Reproduce the important parts locally:

```sh
make lint
```

Runtime files that must never be committed (`webhookrelay/.env/*.env`,
`traefik/letsencrypt/acme.json`, `prometheus/config/prometheus-token`,
`.env.stack`) are created by `scripts/prepare-runtime.sh`, which also runs as
part of `make prepare`. See [docs/ci.md](docs/ci.md) for the allowlist policy
and [SECURITY.md](SECURITY.md) for the credential rotation checklist.

The landing page lives in `site/` and is deployed to GitHub Pages by
`.github/workflows/pages.yml`:

- <https://devsecopson.github.io/awesome-stack/>

Build the artifact locally with `make site` (output in `site/dist/`, no CDN
JavaScript, compiled Tailwind CSS). See [site/README.md](site/README.md) for the
Pages setup.

### Contribute

---

You are welcome to contribute and share new stack(s). Please check the [Contribution Guide](CONTRIBUTE.md) for more details.

`Fork me!` 🥰 🚀
