# SPDX-License-Identifier: MIT
import ctypes
import hashlib
import json
import sys
from pathlib import Path

from cffi import FFI
from purifier_native import load

catalog = json.loads(Path(sys.argv[1]).read_text())
prefix = Path(catalog["prefix"]).resolve()
library = Path(catalog["libraries"]["bzip2"]).resolve()
receipt = json.loads(Path(catalog["targets"]["bzip2"]["ownershipReceipt"]).read_text())
for relative, selection in receipt["targets"]["bzip2"].items():
    selected = (prefix / relative).resolve()
    assert selected == prefix / selection["resolved"]
    assert hashlib.sha256(selected.read_bytes()).hexdigest() == selection["sha256"]

bridge = load("bzip2")
bridge.BZ2_bzlibVersion.restype = ctypes.c_char_p
assert bridge.BZ2_bzlibVersion().startswith(b"1.0.8,")
ffi = FFI()
ffi.cdef("const char *BZ2_bzlibVersion(void);")
assert ffi.string(ffi.dlopen(str(library)).BZ2_bzlibVersion()) == bridge.BZ2_bzlibVersion()
mapped = {
    Path(line.split(maxsplit=5)[5]).resolve()
    for line in Path("/proc/self/maps").read_text().splitlines()
    if "libbz2.so" in line
}
assert library in mapped
