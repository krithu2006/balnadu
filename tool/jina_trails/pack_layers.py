"""Archive the Flutter layer passes as editable OpenRaster documents."""

import argparse
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from zipfile import ZIP_STORED, ZipFile


def package(folder: Path, dest: Path) -> None:
    info = json.loads((folder / "layers.json").read_text(encoding="utf-8"))
    actor = info["actor"]
    side = str(info["side"])
    names = info["backToFront"]
    if actor != folder.name or not names or len(names) != len(set(names)):
        raise ValueError(f"Check layer manifest for {folder}")
    root = ET.Element("image", w=side, h=side, version="0.0.3", name=actor)
    stack = ET.SubElement(root, "stack")
    # OpenRaster lists the top visible layer first.
    for key in reversed(names):
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", key):
            raise ValueError(f"Invalid layer name {key!r}")
        ET.SubElement(
            stack, "layer", name=key, src=f"data/{key}.png",
            x="0", y="0", opacity="1.0", visibility="visible",
        )
    path = dest / f"{actor}.ora"
    with ZipFile(path, "w", compression=ZIP_STORED) as z:
        z.writestr("mimetype", b"image/openraster")
        z.writestr("stack.xml", ET.tostring(root, encoding="UTF-8", xml_declaration=True))
        for key in names:
            z.write(folder / f"{key}.png", f"data/{key}.png")
        z.write(folder / "thumbnail.png", "Thumbnails/thumbnail.png")
        z.write(folder / "mergedimage.png", "mergedimage.png")
    with ZipFile(path) as z:
        if z.testzip() is not None:
            raise ValueError(f"Unreadable member in {path}")
        ordered = ET.fromstring(z.read("stack.xml")).findall("stack/layer")
        if [item.get("name") for item in reversed(ordered)] != names:
            raise ValueError(f"Layer order mismatch in {path}")
    print(f"{actor}   {len(names)} layers   {path.stat().st_size} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("passes", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for animal in ["minku", "mother", "chintu", "chikki", "gajju"]:
        package(args.passes / animal, args.output)

