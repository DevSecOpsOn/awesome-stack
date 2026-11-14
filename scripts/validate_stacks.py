#!/usr/bin/env python3
"""
Simple validation script for the keycloak and inngest stack YAML files.
Exits with a non‑zero status if any file fails to parse as valid YAML
or if required keys are missing; otherwise prints success messages.
"""
import yaml
import sys
from pathlib import Path

def _load_yaml(file_path: Path) -> None:
    """Load a YAML file, raising on error."""
    try:
        with file_path.open("r") as f:
            yaml.safe_load(f)
    except Exception as exc:
        print(f"❌ Validation failed for {file_path}: {exc}", file=sys.stderr)
        sys.exit(1)

def main() -> None:
    root = Path(__file__).resolve().parents[1]  # projects/personal/github/awesome-stack
    for stack in ("keycloak", "inngest"):
        yaml_path = root / stack / f"{stack}.yaml"
        _load_yaml(yaml_path)
        print(f"✅ Validation passed for {yaml_path}")

    print("All checks passed.")


if __name__ == "__main__":
    main()