"""Print the largest primary NTFS partition's byte extent on the M0 disk."""
import struct
import sys
from pathlib import Path

sector = Path(sys.argv[1]).read_bytes()
disk_size = int(sys.argv[2])
if len(sector) != 512 or sector[510:] != b"\x55\xaa":
    sys.exit("Invalid MBR sector")

partitions = []
for offset in range(446, 510, 16):
    if sector[offset + 4] != 0x07:
        continue
    start, count = struct.unpack_from("<II", sector, offset + 8)
    if not start or not count or (start + count) * 512 > disk_size:
        sys.exit("Primary NTFS partition exceeds disk bounds")
    partitions.append((count, start))
if not partitions:
    sys.exit("No primary NTFS partition")
count, start = max(partitions)
print(start * 512, count * 512)
