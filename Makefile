# =============================================================================
# Awesome Stack — one Makefile, three container engines
#
#   docker  : Docker Engine + Swarm  (stack deploy, overlay networks, secrets)
#   kiri    : Kiri (Docker API compatible, Compose only — no Swarm/overlay)
#   podman  : Podman (Compose only — no Swarm/overlay)
#
# The engine is auto-detected from the active Docker context / running daemon.
# Override it explicitly when needed:
#
#   make ENGINE=kiri devsecops
#   make ENGINE=podman deploy
#   make engines            			# show what was detected and what it supports
#
# =============================================================================

DOCKER_CLI := $(shell command -v docker 2>/dev/null)
KIRI_CLI   := $(shell command -v kiri 2>/dev/null)
PODMAN_CLI := $(shell command -v podman 2>/dev/null)
DOCKER_CTX := $(shell $(DOCKER_CLI) context show 2>/dev/null)

# Auto-detection order: kiri context -> reachable docker -> kiri -> podman.
ENGINE ?= $(shell \
  if [ -n "$(DOCKER_CLI)" ]; then \
    if printf '%s' "$(DOCKER_CTX)" | grep -qi kiri; then echo kiri; exit 0; fi; \
    if $(DOCKER_CLI) info >/dev/null 2>&1; then echo docker; exit 0; fi; \
  fi; \
  if [ -n "$(KIRI_CLI)" ] && $(KIRI_CLI) --version >/dev/null 2>&1; then echo kiri; exit 0; fi; \
  if [ -n "$(PODMAN_CLI)" ] && $(PODMAN_CLI) info >/dev/null 2>&1; then echo podman; exit 0; fi; \
  echo docker)

ENGINE := $(strip $(ENGINE))

ENV_FILE := .env.stack

ifeq ($(ENGINE),docker)
ENGINE_DESC    := Docker (Swarm)
SWARM_SUPPORT  := 1
NETWORK_DRIVER := overlay
DEPLOY_MODE    := swarm

#######################################################################################
# If the caller forced ENGINE=docker while the global context is Kiri, pick a
# real Docker context so swarm commands do not hit the Kiri socket.
#######################################################################################

DOCKER_ENGINE_CTX := $(if $(findstring kiri,$(DOCKER_CTX)),$(shell for c in desktop-linux default; do $(DOCKER_CLI) context inspect $$c >/dev/null 2>&1 && { echo $$c; break; }; done),$(DOCKER_CTX))
ENGINE_BIN     := $(DOCKER_CLI) $(if $(strip $(DOCKER_ENGINE_CTX)),--context $(strip $(DOCKER_ENGINE_CTX)))
COMPOSE_BIN    := $(ENGINE_BIN) compose
ENGINE_HINT    := Start Docker Desktop / Rancher Desktop (context '$(strip $(DOCKER_ENGINE_CTX))') and retry.
else ifeq ($(ENGINE),kiri)
ENGINE_DESC    := Kiri (Compose — no Swarm/overlay)
SWARM_SUPPORT  := 0
NETWORK_DRIVER := bridge
DEPLOY_MODE    := compose
ifneq ($(DOCKER_CLI),)
ENGINE_BIN     := $(DOCKER_CLI) --context kiri
COMPOSE_BIN    := $(DOCKER_CLI) --context kiri compose
else
ENGINE_BIN     := $(KIRI_CLI)
COMPOSE_BIN    := $(KIRI_CLI) compose
endif
ENGINE_HINT    := Open the Kiri app so its daemon is running, then retry.
else ifeq ($(ENGINE),podman)
ENGINE_DESC    := Podman (Compose — no Swarm/overlay)
SWARM_SUPPORT  := 0
NETWORK_DRIVER := bridge
DEPLOY_MODE    := compose
ENGINE_BIN     := $(PODMAN_CLI)
COMPOSE_BIN    := $(PODMAN_CLI) compose
ENGINE_HINT    := Start the Podman machine: podman machine start
else
$(error Unsupported ENGINE '$(ENGINE)': use docker, kiri or podman)
endif

# -----------------------------------------------------------------------------
# Engine API socket that stacks such as watchtower bind-mount.
# Docker, Kiri and Podman expose different sockets; resolve the one that
# belongs to the engine running the stack and export it for interpolation.
# Override for custom KIRI_SOCKET / rootless Docker:
#   make ENGINE=kiri devsecops DOCKER_SOCK_PATH=/custom/docker.sock
# -----------------------------------------------------------------------------

ifeq ($(ENGINE),kiri)
DOCKER_SOCK_PATH ?= $(shell $(ENGINE_BIN) context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null | sed -n 's|^unix://||p' | head -n 1)
DOCKER_SOCK_PATH := $(if $(strip $(DOCKER_SOCK_PATH)),$(DOCKER_SOCK_PATH),$(if $(filter Darwin,$(shell uname -s)),$(HOME)/.kiri/run/docker.sock,/run/kiri/docker.sock))
else ifeq ($(ENGINE),podman)
PODMAN_SOCK_PATH := $(shell $(PODMAN_CLI) info --format '{{.Host.RemoteSocket.Path}}' 2>/dev/null | grep -E '^/' | head -n 1)
DOCKER_SOCK_PATH ?= $(PODMAN_SOCK_PATH)
DOCKER_SOCK_PATH := $(if $(strip $(DOCKER_SOCK_PATH)),$(DOCKER_SOCK_PATH),/run/podman/podman.sock)
else
DOCKER_SOCK_PATH ?= $(shell printf '%s\n' "$(DOCKER_HOST)" | sed -n 's|^unix://||p' | head -n 1)
DOCKER_SOCK_PATH := $(if $(strip $(DOCKER_SOCK_PATH)),$(DOCKER_SOCK_PATH),/var/run/docker.sock)
endif
export DOCKER_SOCK_PATH

##########################
# Docker Stack list
##########################
AI := n8n ollama openhands
AIML := aiml
PROXY := traefik ngrok autoxpose
DATABASES := db redis inngest
DOCS := hedgedoc
CI_CD := droneci harness watchtower
CLOUD := ministack miniblue
INFRA := consul runatlantis sablier
MONITORING := dozzle dockhand grafana prometheus
OBSERVABILITY := jaeger otelcol
PAAS := dokploy
PORTALS := portainer
VCS := gogs gitea
SECURITY := vault keycloak passbolt
BACKUP := repliqate
STORAGE := minio
MINIMAL :=  $(DATABASES) $(STORAGE) $(MONITORING) $(OBSERVABILITY) $(SECURITY) gitea harness runatlantis sablier traefik watchtower openhands
DEVOPS := $(AI) $(PROXY) $(DATABASES) $(CI_CD) $(CLOUD) $(PAAS) $(INFRA) $(PORTALS) $(MONITORING) $(OBSERVABILITY) $(VCS) $(STORAGE)
DEVSECOPS := $(DEVOPS) $(SECURITY)

################################
# Increment 887

HOSTS_VERSION := v21

# Resources to prune (volumes are opt-in: volume prune is global and destructive)
PRUNE_VOLUMES ?= 0
RESOURCES := container $(if $(filter 1,$(PRUNE_VOLUMES)),volume)

# Optional subset override, e.g. make deploy STACKS="dozzle grafana"
STACKS ?=

# External volumes declared by stacks (must exist before deploy on every engine)
EXTERNAL_VOLUMES := letsencrypt beszel_data beszel_agent_data hedgedoc uploads

define HOST_ENTRIES
#### docker-stack: $(HOSTS_VERSION) ####
# AI
127.0.0.1 activepieces.docker.local n8n.docker.local hedgedoc.docker.local ollama.docker.local openhands.docker.local openhands-api.docker.local
# AI/ML
127.0.0.1 langchain.docker.local qwen.docker.local pytorch.docker.local tensorflow.docker.local airflow.docker.local
# Databases
127.0.0.1 mongodb.docker.local mongo-express.docker.local mongo-compass.docker.local redis.docker.local clickhouse.docker.local
# Ingress & Proxy stack
127.0.0.1 traefik.docker.local autoxpose.docker.local haproxy.docker.local squid.docker.local
127.0.0.1 ngrok-bb.docker.local ngrok-gh.docker.local
# Infrastructure stack
127.0.0.1 atlantis.docker.local coolify.docker.local consul.docker.local dokku.docker.local dokploy.docker.local easypanel.docker.local kamal.docker.local sablier.docker.local ministack.docker.local miniblue.docker.local
# VCS, CI/CD stack
127.0.0.1 gogs.docker.local
127.0.0.1 droneci-bb.docker.local droneci-gh.docker.local
127.0.0.1 concourse.docker.local harness.docker.local gitea.docker.local gocd.docker.local jenkins.docker.local teamcity.docker.local
# WebUI & Portal stack
127.0.0.1 adminer.docker.local portainer.docker.local devsecopson.docker.local
# Monitoring stack
127.0.0.1 alertmanager.docker.local beszel.docker.local dozzle.docker.local grafana.docker.local prometheus.docker.local jaeger.docker.local dockhand.docker.local
# Logging stack (ELK)
127.0.0.1 elasticsearch.docker.local fluentbit.docker.local kibana.docker.local logstash.docker.local
# Cloud Cost Management stack
127.0.0.1 komiser.docker.local
# Networking stack
# Security stack
127.0.0.1 vault.docker.local passbolt.docker.local bitor.docker.local
# Feature management stack
127.0.0.1 flagsmith.docker.local flagsmith-api.docker.local
# Storage stack
127.0.0.1 minio.docker.local s3.docker.local openio.docker.local repliqate.docker.local
#### docker-stack ####

endef
export HOST_ENTRIES

# Per-engine deploy/remove actions (expanded inside the loops below).
ifeq ($(SWARM_SUPPORT),1)
DEPLOY_ACTION = $(ENGINE_BIN) stack deploy --prune -c "$$FILE" "$$stack"
else
DEPLOY_ACTION = $(COMPOSE_BIN) --env-file $(ENV_FILE) -f "$$FILE" -p "$$stack" up -d --remove-orphans
endif

ifeq ($(SWARM_SUPPORT),1)
SHOW_CMD = $(ENGINE_BIN) stack ls; $(ENGINE_BIN) service ls; $(ENGINE_BIN) container ps
else
SHOW_CMD = $(COMPOSE_BIN) ls; $(ENGINE_BIN) ps -a
endif

# Shared deploy loop: swarm -> stack deploy, kiri/podman -> compose up.
define deploy_loop
@set -a; if [ -f $(ENV_FILE) ]; then while IFS='=' read -r key value; do export "$$key=$$value"; done < $(ENV_FILE); fi; set +a; \
echo "Deploying with $(ENGINE_DESC) [mode=$(DEPLOY_MODE)] ..."; \
FAILED=0; \
for stack in $(1); do \
  FILE=$$(find $$stack -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) | sort | head -n 1); \
  if [ -z "$$FILE" ]; then \
    echo "‼️  No YAML file found for $$stack, skipping deployment ‼️"; \
    continue; \
  fi; \
  if [ "$(SWARM_SUPPORT)" = "0" ]; then \
    if grep -q '^secrets:' "$$FILE" && awk '/^secrets:/{f=1;next} f&&/^[^[:space:]]/{f=0} f' "$$FILE" | grep -q 'external:[[:space:]]*true'; then \
      echo "⚠️  $$stack declares Swarm external secrets — unsupported on $(ENGINE), skipping"; \
      continue; \
    fi; \
    if ! $(COMPOSE_BIN) --env-file $(ENV_FILE) -f "$$FILE" config -q >/dev/null 2>&1; then \
      echo "⚠️  $$stack is not Compose-compatible on $(ENGINE), skipping"; \
      continue; \
    fi; \
  fi; \
  if $(DEPLOY_ACTION); then \
    echo "🛫 Stack $$stack deployed using $$FILE"; \
  else \
    echo "❌ Stack $$stack failed using $$FILE"; \
    FAILED=1; \
  fi; \
  echo "----"; \
done; \
[ $$FAILED -eq 0 ] || { echo "❌ Some stacks failed on $(ENGINE)"; exit 1; }
endef

# Shared remove loop: swarm -> stack rm, kiri/podman -> compose down.
define remove_loop
@echo "🧹 Removing stacks with $(ENGINE_DESC) ..."; \
FAILED=0; \
for stack in $(if $(strip $(STACKS)),$(STACKS),$(DEVSECOPS)); do \
  FILE=$$(find $$stack -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) | sort | head -n 1); \
  if [ "$(SWARM_SUPPORT)" = "1" ]; then \
    if $(ENGINE_BIN) stack ls --format '{{.Name}}' 2>/dev/null | grep -qx "$$stack"; then \
      $(ENGINE_BIN) stack rm "$$stack" && echo "Stack $$stack removed." || { echo "❌ Stack $$stack"; FAILED=1; }; \
    else \
      echo "Stack $$stack not found, skipping."; \
    fi; \
  else \
    if [ -n "$$FILE" ]; then \
      $(COMPOSE_BIN) --env-file $(ENV_FILE) -f "$$FILE" -p "$$stack" down --remove-orphans 2>/dev/null && echo "Stack $$stack removed." || echo "Stack $$stack not running, skipping."; \
    else \
      echo "No YAML file found for $$stack, skipping."; \
    fi; \
  fi; \
done; \
for resource in $(RESOURCES); do $(ENGINE_BIN) $$resource prune -f >/dev/null 2>&1 || true; done; \
echo "🧹 Pruned unused $(RESOURCES)."; \
[ $$FAILED -eq 0 ]
endef

# Define PHONY targets to ensure they always execute
.PHONY: all default setup check check_docker init network volumes secrets runtime-files prepare devops devsecops podman kiri update-hosts show-stacks vault_unseal remove-stack remove-podman droneci help deploy engines lint site

# Default target (shows available parameters)
default: help

# Show available parameters
help:
	@echo "Usage: make [target] [ENGINE=docker|kiri|podman]"
	@echo ""
	@echo "Detected engine: $(ENGINE) — $(ENGINE_DESC) [mode=$(DEPLOY_MODE)]"
	@echo ""
	@echo "Available targets:"
	@echo "  engines        - Show detected engine, capabilities and resolved CLIs"
	@echo "  check          - Verify the selected container engine is running"
	@echo "  init           - Initialize Docker Swarm (no-op on kiri/podman)"
	@echo "  network        - Create overlay (docker) or bridge (kiri/podman) networks"
	@echo "  volumes        - Create external volumes required by the stacks"
	@echo "  secrets        - Create Swarm secrets (docker) or $(ENV_FILE) (kiri/podman)"
	@echo "  runtime-files  - Create git-ignored env files, ACME store and tokens"
	@echo "  prepare        - Run check + init + network + volumes + secrets + runtime-files"
	@echo "  setup          - Prepare the engine and deploy essential stacks"
	@echo "  deploy         - Deploy essential stacks (MINIMAL)"
	@echo "  devops         - Deploy Dev / Ops essential stacks"
	@echo "  devsecops      - Deploy Dev / Sec / Ops essential stacks"
	@echo "  kiri           - Deploy DevSecOps stacks with Kiri (Compose mode)"
	@echo "  podman         - Deploy DevSecOps stacks with Podman (Compose mode)"
	@echo "  update-hosts   - Update /etc/hosts with stack FQDN"
	@echo "  show-stacks    - Show running stacks/containers on the selected engine"
	@echo "  lint           - Reproduce the CI validation locally"
	@echo "  site           - Build the GitHub Pages artifact in site/dist"
	@echo "  remove-stack   - Remove the stacks defined in this Makefile"
	@echo "  remove-podman  - Alias for: make ENGINE=podman remove-stack"
	@echo "  droneci        - Enable repositories and secrets in Drone"
	@echo ""
	@echo "  Tip: target a subset with STACKS=\"dozzle grafana\" (deploy/devops/devsecops)."
	@echo "  Tip: include volumes in pruning with PRUNE_VOLUMES=1 (global, destructive)."
	@echo "---------------------------------------------------------------------------------------"
	@echo "  🚨 At least one parameter must be provided. 🚨"
	@echo ""
	@echo "Engine notes:"
	@echo "  docker : full Swarm mode (overlay networks, docker secrets, routing mesh)"
	@echo "  kiri   : Compose only — no Swarm, no overlay networks; secrets are injected via $(ENV_FILE)"
	@echo "  podman : Compose only — no Swarm, no overlay networks; secrets are injected via $(ENV_FILE)"

# Show detected engine and capabilities
engines:
	@echo "ENGINE          : $(ENGINE) ($(ENGINE_DESC))"
	@echo "Deploy mode     : $(DEPLOY_MODE)"
	@echo "Runtime CLI     : $(ENGINE_BIN)"
	@echo "Compose CLI     : $(COMPOSE_BIN)"
	@echo "Swarm support   : $(if $(filter 1,$(SWARM_SUPPORT)),yes,no)"
	@echo "Network driver  : $(NETWORK_DRIVER)"
	@echo "Docker socket   : $(DOCKER_SOCK_PATH)"
	@echo "Docker context  : $(DOCKER_CTX)$(if $(strip $(DOCKER_ENGINE_CTX)), -> using $(strip $(DOCKER_ENGINE_CTX)),)"
	@echo "Detected CLIs   : docker=$(if $(DOCKER_CLI),$(DOCKER_CLI),-), kiri=$(if $(KIRI_CLI),$(KIRI_CLI),-), podman=$(if $(PODMAN_CLI),$(PODMAN_CLI),-)"

# Default target (runs all setup steps, engine-aware)
setup: prepare deploy

# Check if container engine is running
check:
	@clear 2>/dev/null || true
	@if $(ENGINE_BIN) info >/dev/null 2>&1; then \
		echo "⚙️  $(ENGINE_DESC) is running ($(ENGINE_BIN))."; \
	else \
		echo "❌ $(ENGINE_DESC) is not reachable via: $(ENGINE_BIN)"; \
		echo "💡 $(ENGINE_HINT)"; \
		exit 1; \
	fi

# Initialize Docker Swarm (docker only; no-op on Compose engines)
init:
ifeq ($(SWARM_SUPPORT),1)
	@$(ENGINE_BIN) info 2>/dev/null | grep -q 'Swarm: active' || $(ENGINE_BIN) swarm init
	@echo "🤖 Swarm initialized on $(ENGINE_DESC)."
else
	@echo "ℹ️  $(ENGINE) does not support Docker Swarm; init is a no-op (Compose mode)."
endif

# Create the shared networks using the driver the engine supports
network:
ifeq ($(SWARM_SUPPORT),1)
	@$(ENGINE_BIN) network inspect compose2swarm >/dev/null 2>&1 || $(ENGINE_BIN) network create --driver=overlay --attachable --ipv6=true --ipam-driver=default --scope=swarm compose2swarm
	@$(ENGINE_BIN) network inspect swarm2swarm >/dev/null 2>&1 || $(ENGINE_BIN) network create --driver=overlay --subnet 10.1.0.0/16 --attachable --ipv6=true --ipam-driver=default --scope=swarm swarm2swarm
else
	@$(ENGINE_BIN) network inspect compose2swarm >/dev/null 2>&1 || $(ENGINE_BIN) network create --driver=bridge compose2swarm
	@$(ENGINE_BIN) network inspect swarm2swarm >/dev/null 2>&1 || $(ENGINE_BIN) network create --driver=bridge swarm2swarm
endif
	@echo "🎯 Networks 'compose2swarm' and 'swarm2swarm' ready on $(ENGINE) ($(NETWORK_DRIVER))."

# Create external volumes that compose/stack files reference
volumes:
	@for volume in $(EXTERNAL_VOLUMES); do \
		$(ENGINE_BIN) volume inspect "$$volume" >/dev/null 2>&1 || $(ENGINE_BIN) volume create "$$volume" >/dev/null; \
	done
	@echo "💾 External volumes ready: $(EXTERNAL_VOLUMES)"

# Create secrets: Swarm secrets on docker, .env.stack on every engine
secrets:
	@echo "🔐 Preparing secrets for $(ENGINE_DESC) ..."
	@DB_SECRET="$${DOCKER_SECRET_DB:-dummy-db-password}"; \
	SLACK_SECRET="$${SLACK_ALERTS_HOOK:-xbox-xxxx-yyyy-zzzz}"; \
	umask 077; \
	{ echo "DOCKER_SECRET_DB=$$DB_SECRET"; echo "SLACK_ALERTS_HOOK=$$SLACK_SECRET"; } > $(ENV_FILE); \
	echo "✅ Wrote $(ENV_FILE) (mode 600) for compose substitution."; \
	if [ "$(SWARM_SUPPORT)" = "1" ]; then \
		for pair in "DOCKER_SECRET_DB=$$DB_SECRET" "SLACK_ALERTS_HOOK=$$SLACK_SECRET"; do \
			name=$${pair%%=*}; value=$${pair#*=}; \
			if $(ENGINE_BIN) secret inspect "$$name" >/dev/null 2>&1; then \
				echo "✅ Secret '$$name' already exists."; \
			elif printf '%s' "$$value" | $(ENGINE_BIN) secret create "$$name" - >/dev/null 2>&1; then \
				echo "✅ Secret '$$name' created."; \
			else \
				echo "⚠️  Could not create secret '$$name' (is Swarm initialized?)."; \
			fi; \
		done; \
	else \
		echo "ℹ️  $(ENGINE) has no Swarm secrets; values are injected via $(ENV_FILE)."; \
	fi

# Create the git-ignored runtime files that stack definitions reference
# (webhookrelay env files, Traefik ACME store, Prometheus token). The values are
# placeholders; `make secrets` fills the ones that can be generated locally.
runtime-files:
	@./scripts/prepare-runtime.sh

# Everything a deploy needs, in the right order for every engine
prepare: check init network volumes secrets runtime-files

# Reproduce the CI gate locally. Docker is required for rendering; yamllint and
# shellcheck are optional and skipped with a hint when missing.
lint:
	@./scripts/prepare-runtime.sh
	@python3 -c 'import yaml' 2>/dev/null || { echo "❌ PyYAML is required: python3 -m pip install PyYAML"; exit 1; }
	@python3 scripts/validate_stacks.py --all --compose --stack --allowlist scripts/ci-allowlist.json
	@if command -v yamllint >/dev/null 2>&1; then ./scripts/lint-yaml.sh; else echo "ℹ️  yamllint not installed; skipping YAML lint."; fi
	@if command -v shellcheck >/dev/null 2>&1; then find . -name '*.sh' -not -path './.git/*' -not -path './site/node_modules/*' -print0 | xargs -0 shellcheck; else echo "ℹ️  shellcheck not installed; skipping script lint."; fi

# Build the static site exactly like .github/workflows/pages.yml does.
site:
	@cd site && npm ci --no-audit --no-fund && npm run build

# Deploy DevOps stacks
devops: prepare show-stacks update-hosts
	$(call deploy_loop,$(if $(strip $(STACKS)),$(STACKS),$(DEVOPS)))

# Deploy DevSecOps stacks
devsecops: prepare show-stacks update-hosts
	$(call deploy_loop,$(if $(strip $(STACKS)),$(STACKS),$(DEVSECOPS)))

# Deploy stacks defined in MINIMAL variable
deploy: prepare show-stacks update-hosts
	@echo "Deploying selected stacks ..."
	$(call deploy_loop,$(if $(strip $(STACKS)),$(STACKS),$(MINIMAL)))

# Convenience aliases to force a specific engine for a full DevSecOps deploy
kiri:
	@$(MAKE) --no-print-directory ENGINE=kiri devsecops

podman:
	@$(MAKE) --no-print-directory ENGINE=podman devsecops

# Update /etc/hosts file with stack FQDN
SKIP_HOSTS ?= 0
update-hosts:
ifeq ($(SKIP_HOSTS),1)
	@echo "ℹ️  Skipping /etc/hosts update (SKIP_HOSTS=1)."
else
	@echo "Checking /etc/hosts for stack entries ..."
	@BACKUP_DATE=$$(date "+%Y%m%d_%H%M%S"); \
	BACKUP_FILE="/etc/hosts_back_$$BACKUP_DATE"; \
	START_MARKER="#### docker-stack: $(HOSTS_VERSION) ####"; \
	END_MARKER="#### docker-stack ####"; \
	TEMP_FILE="/tmp/hosts_entries_$$$$"; \
	EXISTING_FILE="/tmp/existing_entries_$$$$"; \
	TEMP_HOSTS="/tmp/hosts_temp_$$$$"; \
	echo "$$HOST_ENTRIES" > "$$TEMP_FILE"; \
	if ! grep -q "$$START_MARKER" /etc/hosts; then \
		echo "Stack entries not found in /etc/hosts. Adding them ..."; \
		sudo cp /etc/hosts "$$BACKUP_FILE"; \
		echo "Backup created: $$BACKUP_FILE"; \
		echo "" | sudo tee -a /etc/hosts > /dev/null; \
		cat "$$TEMP_FILE" | sudo tee -a /etc/hosts > /dev/null; \
		echo "Stack entries added to /etc/hosts"; \
	else \
		awk "/$$START_MARKER/,/$$END_MARKER/" /etc/hosts > "$$EXISTING_FILE" 2>/dev/null || echo "" > "$$EXISTING_FILE"; \
		if ! diff -q "$$EXISTING_FILE" "$$TEMP_FILE" >/dev/null 2>&1; then \
			echo "Stack entries differ. Updating /etc/hosts ..."; \
			sudo cp /etc/hosts "$$BACKUP_FILE"; \
			echo "Backup created: $$BACKUP_FILE"; \
			awk "BEGIN{skip=0} /$$START_MARKER/{skip=1} !skip{print} /$$END_MARKER/{skip=0; next}" /etc/hosts > "$$TEMP_HOSTS"; \
			sudo cp "$$TEMP_HOSTS" /etc/hosts; \
			cat "$$TEMP_FILE" | sudo tee -a /etc/hosts > /dev/null; \
			echo "Stack entries updated in /etc/hosts"; \
		else \
			echo "Stack entries in /etc/hosts are up to date. No changes needed."; \
		fi; \
	fi; \
	rm -f "$$TEMP_FILE" "$$EXISTING_FILE" "$$TEMP_HOSTS"
endif

# Remove stacks and prune resources on the selected engine
remove-stack:
	$(call remove_loop)

# Backwards compatible alias
remove-podman:
	@$(MAKE) --no-print-directory ENGINE=podman remove-stack

# Show running stacks/containers on the selected engine
show-stacks: check
	@echo "⚙️  Listing stacks/containers on $(ENGINE_DESC)."
	@{ $(SHOW_CMD); } 2>/dev/null || $(ENGINE_BIN) ps -a || true

# Drone CI setup: enable repositories in Drone

ORG := rdgacarvalho
REPOS := docker helm kubernetes terraform

droneci:

	@echo "Enabling repositories in Drone..."
	@for repo in $(REPOS); do \
		echo "Enabling repository $$repo in Drone..."; \
		drone repo sync $(ORG)/$$repo; \
		drone repo enable $(ORG)/$$repo; \
		drone repo update --trusted $(ORG)/$$repo; \
		drone repo chown $(ORG)/$$repo; \
	done

	@echo "✅ Repositories enabled in Drone.";
	drone repo ls $(ORG)

	@echo "🔐 Creating Drone organization secrets..."
	@if [ -n "$$DOCKER_SECRET_DB" ]; then \
		echo "Creating DOCKER_DB_SECRET in Drone..."; \
		echo "$$DOCKER_SECRET_DB" | base64 > DOCKER_SECRET_DB.base64; \
		echo "$$SLACK_ALERTS_HOOK" | base64 > SLACK_ALERTS_HOOK.base64; \
		echo "$$slack_deploys_hook" | base64 > SLACK_WEBHOOK.base64; \
		drone orgsecret add --allow-pull-request  $(ORG) DOCKER_SECRET_DB --data "$$DOCKER_SECRET_DB" || echo "⚠️  DOCKER_DB_SECRET already exists or failed to create"; \
		drone orgsecret add --allow-pull-request  $(ORG) SLACK_ALERTS_HOOK --data "$$SLACK_ALERTS_HOOK" || echo "⚠️  SLACK_ALERTS_HOOK already exists or failed to create"; \
		drone orgsecret add --allow-pull-request  $(ORG) SLACK_WEBHOOK --data "$$SLACK_WEBHOOK" || echo "⚠️  SLACK_WEBHOOK already exists or failed to create"; \
		echo "✅ Drone organization secrets setup completed"; \
		rm -f DOCKER_SECRET_DB.base64 SLACK_ALERTS_HOOK.base64 SLACK_WEBHOOK.base64; \
	else \
		echo "⚠️  Drone CLI not found, skipping organization secrets creation"; \
		echo "💡 Install Drone CLI: curl -L https://github.com/harness/drone-cli/releases/latest/download/drone_darwin_$$(uname -p).tar.gz | tar zx"; \
	fi
	@drone orgsecret ls $(ORG)

# check: validate-stacks

# validate-stacks:
# 	@python3 scripts/validate_stacks.py
