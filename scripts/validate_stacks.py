#!/usr/bin/env python3
"""Validate every awesome-stack YAML file.

Checks:
  * YAML parses (including anchors / merge keys).
  * No duplicate mapping keys (a silent-overwrite trap in stack files).
  * Every stack declares a ``services`` mapping.
  * Optional: ``docker compose config`` and ``docker stack config`` render.
  * Reports ``:latest`` images and services without resource limits as warnings.

Usage:
  python scripts/validate_stacks.py                 # keycloak + inngest (legacy default)
  python scripts/validate_stacks.py --all           # every stack
  python scripts/validate_stacks.py --all --compose --stack
  python scripts/validate_stacks.py autoxpose dozzle --compose
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_ALLOWLIST = ROOT / "scripts" / "ci-allowlist.json"
STACK_SUFFIXES = {".yaml", ".yml"}
SKIP_DIRS = {
    ".git",
    ".github",
    ".stitch",
    "docs",
    "scripts",
    "site",
    "tests",
}


class ValidationError(Exception):
    pass


def _mapping_key(node: yaml.Node) -> str | None:
    if isinstance(node, yaml.ScalarNode):
        return str(node.value)
    return None


def check_duplicate_keys(node: yaml.Node, source: Path) -> None:
    """Walk the YAML node tree and reject duplicate mapping keys.

    ``<<`` is the YAML merge key and may be repeated only once; it is ignored
    here because merge overrides are legal and resolved by the loader.
    """
    if isinstance(node, yaml.MappingNode):
        seen: set[str] = set()
        for key_node, value_node in node.value:
            key = _mapping_key(key_node)
            if key is not None and key != "<<":
                if key in seen:
                    mark = key_node.start_mark
                    raise ValidationError(
                        f"{source}:{mark.line + 1}:{mark.column + 1}: "
                        f"duplicate mapping key {key!r}"
                    )
                seen.add(key)
            check_duplicate_keys(value_node, source)
    elif isinstance(node, yaml.SequenceNode):
        for item in node.value:
            check_duplicate_keys(item, source)


def load_yaml(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    try:
        node = yaml.compose(text, Loader=yaml.SafeLoader)
    except yaml.YAMLError as exc:
        raise ValidationError(f"{path}: invalid YAML: {exc}") from exc

    if node is None:
        raise ValidationError(f"{path}: file is empty")
    check_duplicate_keys(node, path)
    try:
        data = yaml.safe_load(text)
    except yaml.YAMLError as exc:
        raise ValidationError(f"{path}: invalid YAML: {exc}") from exc
    if not isinstance(data, dict):
        raise ValidationError(f"{path}: top level must be a mapping")
    return data


def discover_stacks() -> dict[str, list[Path]]:
    stacks: dict[str, list[Path]] = {}
    for entry in sorted(ROOT.iterdir()):
        if not entry.is_dir() or entry.name in SKIP_DIRS or entry.name.startswith("."):
            continue
        files = sorted(
            p for p in entry.iterdir() if p.is_file() and p.suffix in STACK_SUFFIXES
        )
        if files:
            stacks[entry.name] = files
    return stacks


def load_allowlist(path: Path) -> dict[str, dict[str, str]]:
    if not path.exists():
        return {"compose": {}, "stack": {}}
    data = json.loads(path.read_text(encoding="utf-8"))
    return {
        "compose": data.get("compose", {}),
        "stack": data.get("stack", {}),
    }


def docker_available() -> bool:
    return shutil.which("docker") is not None


def run_config(kind: str, compose_file: Path) -> tuple[bool, str]:
    if kind == "compose":
        cmd = ["docker", "compose", "-f", str(compose_file), "config", "-q"]
    else:
        cmd = ["docker", "stack", "config", "-c", str(compose_file)]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    output = (proc.stderr or proc.stdout or "").strip()
    return proc.returncode == 0, output


def _image_latest_warnings(stack: str, data: dict) -> list[str]:
    warnings: list[str] = []
    services = data.get("services") or {}
    if not isinstance(services, dict):
        return [f"{stack}: 'services' must be a mapping"]
    for name, service in services.items():
        if not isinstance(service, dict):
            continue
        image = service.get("image")
        if isinstance(image, str) and image.endswith(":latest"):
            warnings.append(f"{stack}/{name}: image uses ':latest' ({image})")
        deploy = service.get("deploy") or {}
        resources = deploy.get("resources") if isinstance(deploy, dict) else None
        if isinstance(deploy, dict) and not resources:
            warnings.append(f"{stack}/{name}: no deploy.resources limits")
    return warnings


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stacks", nargs="*", help="stack directory names")
    parser.add_argument("--all", action="store_true", help="validate every stack")
    parser.add_argument("--compose", action="store_true", help="render with docker compose config")
    parser.add_argument("--stack", action="store_true", help="render with docker stack config")
    parser.add_argument(
        "--allowlist",
        type=Path,
        default=DEFAULT_ALLOWLIST,
        help="JSON file with known rendering exceptions",
    )
    parser.add_argument("--quiet", action="store_true", help="only print problems and the summary")
    args = parser.parse_args()

    if args.all or args.compose or args.stack:
        selected = sorted(discover_stacks())
    elif args.stacks:
        selected = args.stacks
    else:
        selected = ["keycloak", "inngest"]

    stacks = discover_stacks()
    unknown = [name for name in selected if name not in stacks]
    if unknown:
        parser.error(f"unknown stack(s): {', '.join(unknown)}")

    allowlist = load_allowlist(args.allowlist)
    if (args.compose or args.stack) and not docker_available():
        print("⚠️  docker CLI not found; skipping compose/stack rendering.", file=sys.stderr)
        args.compose = args.stack = False

    errors: list[str] = []
    warnings: list[str] = []
    rendered = 0

    for stack in selected:
        files = stacks[stack]
        first = files[0]
        if not args.quiet:
            print(f"🔎 {stack}: {', '.join(p.name for p in files)}")

        for path in files:
            try:
                data = load_yaml(path)
            except ValidationError as exc:
                errors.append(str(exc))
                continue

            if "services" not in data:
                errors.append(f"{path}: missing required 'services' mapping")
                continue

            warnings.extend(_image_latest_warnings(stack, data))

        for kind, enabled in (("compose", args.compose), ("stack", args.stack)):
            if not enabled:
                continue
            if kind in allowlist and stack in allowlist[kind]:
                if not args.quiet:
                    print(f"   ↷ {kind}: allowlisted — {allowlist[kind][stack]}")
                continue
            ok, output = run_config(kind, first)
            rendered += 1
            if not ok:
                detail = output.splitlines()[-1] if output else "unknown error"
                errors.append(f"{first}: {kind} config failed: {detail}")

        if not args.quiet and not any(e.startswith(str(first)) for e in errors):
            print(f"   ✅ {stack} parsed")

    if warnings and not args.quiet:
        print("\n⚠️  Non-blocking warnings:", file=sys.stderr)
        for warning in warnings:
            print(f"   • {warning}", file=sys.stderr)

    print(
        f"\nSummary: {len(selected)} stack(s), {len(errors)} error(s), "
        f"{len(warnings)} warning(s), {rendered} render(s) checked."
    )
    if errors:
        print("\n❌ Validation failed:", file=sys.stderr)
        for error in errors:
            print(f"   • {error}", file=sys.stderr)
        return 1

    print("✅ All checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
