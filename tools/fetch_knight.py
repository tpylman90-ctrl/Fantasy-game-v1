"""Fetch and verify the CC0 Knight for source checkouts."""
import hashlib
import io
from pathlib import Path
from urllib.request import urlopen
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1]
revision = "672074b73ba276876a19e8816ecdc5241817ab47"
url = "https://codeload.github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/zip/" + revision
with urlopen(url, timeout=45) as response:
    archive_bytes = response.read()
with ZipFile(io.BytesIO(archive_bytes)) as archive:
    entry = next(name for name in archive.namelist() if name.endswith("/Characters/gltf/Knight.glb"))
    model = archive.read(entry)
if hashlib.sha256(model).hexdigest() != "60428e3abc09ba83e595d256e3af8c5c976b46cdae599f0802fc82b4a3445168":
    raise ValueError("Knight GLB checksum mismatch")
destination = root / "assets" / "characters" / "knight.glb"
destination.parent.mkdir(parents=True, exist_ok=True)
destination.write_bytes(model)
