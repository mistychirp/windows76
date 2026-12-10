"""Add the opt-in adapter to a fresh, checksum-pinned Notepad++ source tree."""
from pathlib import Path
import shutil
import sys

repo = Path(__file__).resolve().parents[1]
src = Path(sys.argv[1]) / "PowerEditor/src"
manager = src / "dpiManagerV2.cpp"
text = manager.read_text(encoding="utf-8")
edits = (
    ('#include "dpiManagerV2.h"', '#include "dpiManagerV2.h"\n#include "W76NppDpi/adapter.h"'),
    ("void DPIManagerV2::initDpiAPI()\n{", "void DPIManagerV2::initDpiAPI()\n{\n\tW76NppDpi::initialize();"),
    ("\treturn _fnGetSystemMetricsForDpi(nIndex, dpi);",
     "\treturn W76NppDpi::metric(nIndex, dpi, _fnGetSystemMetricsForDpi);"),
    ("\treturn _fnAdjustWindowRectExForDpi(lpRect, dwStyle, bMenu, dwExStyle, dpi) == TRUE;",
     "\treturn W76NppDpi::rectangle(lpRect, dwStyle, bMenu, dwExStyle, dpi, _fnAdjustWindowRectExForDpi) == TRUE;"),
    ("\treturn _fnGetDpiForSystem();", "\treturn W76NppDpi::system(_fnGetDpiForSystem);"),
    ("""\tif (hWnd != nullptr)
\t{
\t\tif (const auto dpi = _fnGetDpiForWindow(hWnd); dpi > 0)
\t\t{
\t\t\treturn dpi;
\t\t}
\t}
\treturn DPIManagerV2::getDpiForSystem();""",
     "\treturn W76NppDpi::window(hWnd, _fnGetDpiForWindow, _fnGetDpiForSystem);"),
)
for original, replacement in edits:
    if text.count(original) != 1:
        raise SystemExit(f"Expected exactly one upstream DPI manager match: {original}")
    text = text.replace(original, replacement)
shutil.copytree(repo / "src/npp-dpi", src / "W76NppDpi")
manager.write_text(text, encoding="utf-8", newline="\n")
