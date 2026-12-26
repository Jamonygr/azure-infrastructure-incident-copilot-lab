"""Check local references, SVG accessibility and embedded script syntax."""
import re
import subprocess
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SKIP = {".git", ".lab", ".terraform", "node_modules"}
errors = []
links = 0
for doc in ROOT.rglob("*.md"):
    if SKIP.intersection(doc.relative_to(ROOT).parts):
        continue
    text = doc.read_text(encoding="utf-8")
    if text.count("```") % 2:
        errors.append(f"{doc}: open code fence")
    for title, url in re.findall(r"\[([^\]]*)\]\(([^)]+)\)", text):
        if url.startswith(("https://", "http://", "#")):
            continue
        links += 1
        ref = (doc.parent / url.split("#")[0]).resolve()
        if (ref != ROOT and ROOT not in ref.parents) or not ref.exists():
            errors.append(f"{doc}: invalid local reference {url}")
        if ref.suffix.lower() in {".png", ".svg"} and not title.strip():
            errors.append(f"{doc}: missing alt text for {url}")

for svg in (ROOT / "docs" / "images").glob("*.svg"):
    root = ET.parse(svg).getroot()
    for element in ("title", "desc"):
        if not root.findtext("{http://www.w3.org/2000/svg}" + element):
            errors.append(f"{svg}: {element} missing")
    if root.findall(".//{http://www.w3.org/2000/svg}script"):
        errors.append(f"{svg}: unexpected script")
subprocess.run(["node", "--check", str(ROOT / "dashboard/app.js")], check=True)

if not links:
    errors.append("No local references were checked. Verify the documentation root.")
if errors:
    raise SystemExit("\n".join(errors))
print(f"Verified {links} local references, SVG descriptions and dashboard syntax.")
