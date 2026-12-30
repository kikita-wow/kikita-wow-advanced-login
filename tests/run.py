"""Run the contract tests with Lupa's Lua 5.1 runtime."""
import os
from pathlib import Path
from lupa.lua51 import LuaRuntime

os.chdir(Path(__file__).resolve().parent.parent)
LuaRuntime().execute(Path("tests/contract.lua").read_text(encoding="utf-8"))
