"""Independent native extension controls for the pinned CPython archives."""
import importlib
import importlib.machinery
import os
import struct
import sys
import time

def normalized(path):
    return os.path.normcase(os.path.abspath(path))

def extension(name):
    module = importlib.import_module(name)
    expected = os.path.join(os.path.dirname(sys.executable), name + ".pyd")
    assert normalized(module.__file__) == normalized(expected), module.__file__
    assert isinstance(module.__spec__.loader, importlib.machinery.ExtensionFileLoader)
    print("native origin=" + module.__file__, flush=True)
    return module

version, bits, case = sys.argv[1:4]
assert sys.version_info[:3] == tuple(map(int, version.split(".")))
assert struct.calcsize("P") * 8 == int(bits)
print("version=%s bits=%s case=%s" % (version, bits, case), flush=True)
if case == "_ctypes":
    extension("_ctypes")
elif case == "ctypes":
    import ctypes
    from ctypes import wintypes
    extension("_ctypes")
    assert ctypes.sizeof(ctypes.c_void_p) * 8 == int(bits)
    pid = ctypes.windll.kernel32.GetCurrentProcessId
    pid.argtypes = []
    pid.restype = wintypes.DWORD
    assert pid() == os.getpid()
    print("ctypes origin=" + ctypes.__file__, flush=True)
    print("ctypes ABI and PID PASS", flush=True)
elif case == "_decimal":
    decimal = extension("_decimal")
    assert decimal.Decimal("0.1") + decimal.Decimal("0.2") == decimal.Decimal("0.3")
elif case == "observe":
    # No ctypes or explicit provider loading: signal readiness using a file.
    ready, release = sys.argv[4:]
    with open(ready, "xb") as marker:
        marker.write(b"ready")
    deadline = time.monotonic() + 30
    while not os.path.isfile(release):
        if time.monotonic() >= deadline:
            raise TimeoutError("observer did not release process")
        time.sleep(0.05)
else:
    raise ValueError(case)
print("CONTROL PASS " + case, flush=True)
