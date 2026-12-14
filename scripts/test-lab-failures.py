import glob
import os
import sys
import xml.etree.ElementTree as ET

root = sys.argv[1] if len(sys.argv) > 1 else "results"
for path in sorted(glob.glob(os.path.join(root, "*", "test_result_*.xml"))):
    device = os.path.basename(os.path.dirname(path))
    cases = ET.parse(path).getroot().iter("testcase")
    failed = [(c.get("name"), c.find("failure")) for c in cases]
    failed = [(name, f) for name, f in failed if f is not None]
    if not failed:
        continue
    print(f"### Failed on {device}\n")
    for name, failure in failed:
        lines = [
            line
            for line in (failure.text or "").splitlines()
            if line.strip() and not line.lstrip().startswith(("at ", "#"))
        ]
        detail = "\n".join(lines[1:8])
        print(f"**{name}**\n\n```\n{detail}\n```\n")
