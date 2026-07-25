"""
TradingTV Plugin Loader (example skeleton)
------------------------------------------
Load indicator, overlay and output plugins dynamically. Each plugin provides
a `plugin.json` manifest and optionally a Python module that implements a
standard interface (see README / docs).
"""
from __future__ import annotations

import json
import importlib
import logging
from pathlib import Path
from typing import Any

log = logging.getLogger(__name__)

PLUGIN_ROOT = Path(__file__).resolve().parent
CATEGORIES = ("indicators", "overlays", "outputs")


class PluginManifest:
    def __init__(self, path: Path):
        self.path = path
        self.root = path.parent
        self.data = json.loads(path.read_text())

    def __getitem__(self, key: str) -> Any:
        return self.data[key]

    def get(self, key: str, default=None) -> Any:
        return self.data.get(key, default)

    @property
    def name(self) -> str:
        return self.data.get("name", self.root.name)


def discover(category: str) -> list[PluginManifest]:
    if category not in CATEGORIES:
        raise ValueError(f"Unknown plugin category: {category}")
    found: list[PluginManifest] = []
    category_dir = PLUGIN_ROOT / category
    if not category_dir.exists():
        return found
    for plugin_dir in category_dir.iterdir():
        manifest = plugin_dir / "plugin.json"
        if manifest.is_file():
            pm = PluginManifest(manifest)
            if pm.get("enabled", True):
                found.append(pm)
    log.info("Discovered %d plugin(s) in category '%s'", len(found), category)
    return found


def load_module(manifest: PluginManifest, module_name: str = "plugin"):
    """Dynamically import a plugin's Python module if one exists."""
    py_file = manifest.root / f"{module_name}.py"
    if not py_file.exists():
        return None
    spec = importlib.util.spec_from_file_location(
        f"tradingtv.plugins.{manifest.name}.{module_name}", py_file
    )
    if spec is None or spec.loader is None:
        return None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod
