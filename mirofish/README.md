# MiroFish

[MiroFish](https://github.com/666ghj/MiroFish) is a swarm-intelligence
simulation engine: upload seed material (Markdown, PDF, TXT) and a prediction
prompt, and a multi-agent simulation builds a parallel digital world and
produces a report.

The stack runs one container behind Traefik:

- Web UI: <http://mirofish.docker.local>
- Backend health: `http://127.0.0.1:5001/health` inside the container

The Vite UI proxies `/api` to the Flask backend on port 5001, and its Host check
is configured for `mirofish.docker.local`. Direct host ports are commented out
in `mirofish.yaml`; uncomment the `ports` block to publish `3000` and `5001`.

## Configuration

MiroFish needs an OpenAI-SDK-compatible LLM and a Zep Cloud API key. Export the
variables in your shell (the Makefile passes them through to the deploy) before
deploying; the stack interpolates them at deploy time:

```bash
export LLM_API_KEY="..."
export LLM_BASE_URL="https://dashscope.aliyuncs.com/compatible-mode/v1"
export LLM_MODEL_NAME="qwen-plus"
export ZEP_API_KEY="..."
```

Optional faster-model variables (`LLM_BOOST_API_KEY`, `LLM_BOOST_BASE_URL`,
`LLM_BOOST_MODEL_NAME`) are documented upstream and left out of the stack by
default.

## Deploy

```bash
make prepare
make deploy STACKS="mirofish"
```

Or with Compose engines (`make ENGINE=kiri` / `make ENGINE=podman`):

```bash
make ENGINE=docker deploy STACKS="mirofish"
```

State is stored in the `mirofish_uploads` volume (`/app/backend/uploads`).
Remove the stack with `make remove-stack STACKS="mirofish"`.

> Simulation output is hypothesis generation, not proof of demand, revenue, or
> real-world behavior. Run small round counts first; LLM usage can be costly.
