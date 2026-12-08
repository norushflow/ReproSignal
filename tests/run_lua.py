"""Run smoke.lua with a local Lua shared library; no dependency installed."""
import ctypes as C
import ctypes.util
from pathlib import Path
import os

os.chdir(Path(__file__).resolve().parents[1])
lib = ctypes.util.find_library("lua5.4")
if not lib:
    raise SystemExit("Install Lua 5.4 or use: lua tests/smoke.lua")
L = C.CDLL(lib)
L.luaL_newstate.restype = C.c_void_p
L.luaL_openlibs.argtypes = [C.c_void_p]
L.luaL_loadfilex.argtypes = [C.c_void_p, C.c_char_p, C.c_char_p]
L.lua_pcallk.argtypes = [C.c_void_p, C.c_int, C.c_int, C.c_int, C.c_longlong, C.c_void_p]
L.lua_tolstring.argtypes = [C.c_void_p, C.c_int, C.c_void_p]
L.lua_tolstring.restype = C.c_char_p
L.lua_close.argtypes = [C.c_void_p]
state = L.luaL_newstate()
if not state:
    raise SystemExit("Lua could not allocate a state")
try:
    L.luaL_openlibs(state)
    if L.luaL_loadfilex(state, b"tests/smoke.lua", None) or L.lua_pcallk(state, 0, 0, 0, 0, None):
        raise SystemExit(L.lua_tolstring(state, -1, None).decode("utf-8", errors="replace"))
finally:
    L.lua_close(state)
