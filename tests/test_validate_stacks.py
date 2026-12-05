"""Unit tests for scripts/validate_stacks.py.

These run without Docker. Rendering (`--compose` / `--stack`) is covered by the
`stacks` CI job against a real Docker engine.
"""

from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts" / "validate_stacks.py"

spec = importlib.util.spec_from_file_location("validate_stacks", SCRIPT)
assert spec and spec.loader
validate_stacks = importlib.util.module_from_spec(spec)
sys.modules["validate_stacks"] = validate_stacks
spec.loader.exec_module(validate_stacks)


def write(tmp_path: Path, name: str, content: str) -> Path:
    path = tmp_path / name
    path.write_text(content, encoding="utf-8")
    return path


def test_loads_valid_stack(tmp_path: Path) -> None:
    path = write(
        tmp_path,
        "stack.yaml",
        "services:\n  web:\n    image: nginx:1.27-alpine\n",
    )
    data = validate_stacks.load_yaml(path)
    assert data["services"]["web"]["image"] == "nginx:1.27-alpine"


def test_duplicate_mapping_key_is_rejected(tmp_path: Path) -> None:
    path = write(
        tmp_path,
        "stack.yaml",
        "services:\n  web:\n    image: nginx:1.27\n    image: nginx:1.26\n",
    )
    with pytest.raises(validate_stacks.ValidationError, match="duplicate mapping key"):
        validate_stacks.load_yaml(path)


def test_merge_keys_are_allowed(tmp_path: Path) -> None:
    path = write(
        tmp_path,
        "stack.yaml",
        "x-labels: &labels\n  traefik.enable: 'true'\n"
        "services:\n  web:\n    image: nginx:1.27\n    labels:\n      <<: *labels\n",
    )
    data = validate_stacks.load_yaml(path)
    assert data["services"]["web"]["labels"]["traefik.enable"] == "true"


def test_invalid_yaml_is_rejected(tmp_path: Path) -> None:
    path = write(tmp_path, "stack.yaml", "services: [unclosed\n")
    with pytest.raises(validate_stacks.ValidationError):
        validate_stacks.load_yaml(path)


def test_empty_file_is_rejected(tmp_path: Path) -> None:
    path = write(tmp_path, "stack.yaml", "\n")
    with pytest.raises(validate_stacks.ValidationError, match="empty"):
        validate_stacks.load_yaml(path)


def test_image_and_resource_warnings(tmp_path: Path) -> None:
    path = write(
        tmp_path,
        "stack.yaml",
        "services:\n"
        "  web:\n"
        "    image: nginx:latest\n"
        "  api:\n"
        "    image: example/api:1.2.3\n"
        "    deploy:\n"
        "      resources:\n"
        "        limits:\n"
        "          cpus: '0.5'\n",
    )
    data = validate_stacks.load_yaml(path)
    warnings = validate_stacks._image_latest_warnings("demo", data)
    assert "demo/web: image uses ':latest' (nginx:latest)" in warnings
    assert "demo/api: no deploy.resources limits" not in warnings


def test_repository_allowlist_is_valid_json() -> None:
    path = ROOT / "scripts" / "ci-allowlist.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    assert set(data) >= {"compose", "stack"}
    known_stacks = set(validate_stacks.discover_stacks())
    for kind in ("compose", "stack"):
        unknown = set(data[kind]) - known_stacks
        assert not unknown, f"allowlist references unknown stacks: {unknown}"


def test_discovery_skips_tooling_directories() -> None:
    stacks = validate_stacks.discover_stacks()
    assert "traefik" in stacks
    assert "scripts" not in stacks
    assert "site" not in stacks
    assert "docs" not in stacks
