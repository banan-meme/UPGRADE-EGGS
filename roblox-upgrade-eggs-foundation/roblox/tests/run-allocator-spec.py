#!/usr/bin/env python3
"""Optional runner for FarmAllocatorSpec.luau via Lupa (pip install lupa).

Usage from the package root:  python3 roblox/tests/run-allocator-spec.py
Prints SKIP and exits 0 when Lupa is not installed, so the Node test suite
can call this unconditionally.
"""
import pathlib
import sys

try:
    from lupa import LuaRuntime
except ImportError:
    print("FarmAllocatorSpec: SKIP (lupa not installed; install with: pip install lupa)")
    sys.exit(0)

root = pathlib.Path(__file__).resolve().parents[2]
spec_path = root / "roblox" / "tests" / "FarmAllocatorSpec.luau"

lua = LuaRuntime()
arg_table = lua.table()
arg_table[0] = str(spec_path)
lua.globals()["arg"] = arg_table
lua.execute(spec_path.read_text(encoding="utf-8"))
