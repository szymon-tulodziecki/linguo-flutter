import glob
import os
import re
import sys
import xml.etree.ElementTree as ET

STACK_FRAME = ("at ", "#")
FLUTTER_HEADER = "EXCEPTION CAUGHT BY"
DETAIL_LINES = 8
LOGCAT_EXCEPTIONS = 5
LOGCAT_TAG = re.compile(r"\bflutter\s*:\s?(.*)$")


def fenced(text):
    return f"~~~~\n{text}\n~~~~\n"


def failure_detail(problem):
    text = problem.text or problem.get("message") or ""
    lines = [
        line
        for line in text.splitlines()
        if line.strip()
        and FLUTTER_HEADER not in line
        and not line.lstrip().startswith(STACK_FRAME)
    ]
    return "\n".join(lines[:DETAIL_LINES]) or "No message was recorded."


def failed_cases(path):
    try:
        cases = ET.parse(path).getroot().iter("testcase")
    except ET.ParseError as error:
        return None, f"Could not read {path}: {error}"
    failed = []
    for case in cases:
        problem = case.find("failure")
        if problem is None:
            problem = case.find("error")
        if problem is not None:
            failed.append((case.get("name"), failure_detail(problem)))
    return failed, None


def logcat_exceptions(path):
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8", errors="replace") as log:
        messages = [m.group(1) for m in map(LOGCAT_TAG.search, log) if m]
    found = []
    for index, line in enumerate(messages):
        if FLUTTER_HEADER in line:
            block = []
            for text in messages[index + 1 :]:
                if text.startswith(("═", "When the exception")):
                    break
                if text.strip() and not text.lstrip().startswith(STACK_FRAME):
                    block.append(text)
            found.append("\n".join(block[:DETAIL_LINES]))
    return found[:LOGCAT_EXCEPTIONS]


root = sys.argv[1] if len(sys.argv) > 1 else "results"
for folder in sorted(glob.glob(os.path.join(root, "*"))):
    device = os.path.basename(folder)
    failures = []
    for path in sorted(glob.glob(os.path.join(folder, "test_result_*.xml"))):
        failed, problem = failed_cases(path)
        if problem:
            print(f"{problem}\n")
            continue
        failures.extend(failed)
    if not failures:
        continue
    print(f"### Failed on {device}\n")
    for name, detail in failures:
        print(f"**{name}**\n\n{fenced(detail)}")
    exceptions = logcat_exceptions(os.path.join(folder, "logcat"))
    if exceptions:
        print(f"Flutter exceptions in the {device} log:\n")
        for exception in exceptions:
            print(fenced(exception))
