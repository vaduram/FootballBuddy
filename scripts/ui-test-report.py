"""usage: ui-test-report.py <results dir> <app>...
Reads <dir>/<app>.xcresult with xcresulttool and writes <dir>/report/report.md and the pictures the tests took."""
import json
import pathlib
import re
import subprocess
import sys


def tool(*arguments):
    done = subprocess.run(["xcrun", "xcresulttool", *arguments], capture_output=True, text=True)
    if done.returncode != 0:
        print(done.stderr.strip(), file=sys.stderr)
        return None
    return done.stdout


def cases(nodes, suite=""):
    for node in nodes:
        if node.get("nodeType") == "Test Case":
            yield suite, node
        else:
            name = node.get("name", "") if node.get("nodeType") == "Test Suite" else suite
            yield from cases(node.get("children", []), name)


def messages(node):
    for child in node.get("children", []):
        if child.get("nodeType") == "Failure Message":
            yield child.get("name", "")
        yield from messages(child)


def pictures(bundle, work, target):
    """{test identifier: [file]} of the PNG attachments, as JPEGs a zip can carry."""
    if tool("export", "attachments", "--path", str(bundle), "--output-path", str(work)) is None:
        return {}
    found = {}
    for test in json.loads((work / "manifest.json").read_text()):
        identifier = test.get("testIdentifier", "").replace("()", "")
        for item in test.get("attachments", []):
            source = work / item["exportedFileName"]
            if source.suffix.lower() not in (".png", ".jpg", ".jpeg", ".heic"):
                continue
            # "name_0_<UUID>.png"
            name = re.sub(r"(_\d+)?_[0-9A-F-]{36}$", "", pathlib.Path(item.get("suggestedHumanReadableName", source.stem)).stem)
            name = re.sub(r"[^A-Za-z0-9._-]+", "-", f"{identifier.replace('/', '-')}-{name}")
            file = target / f"{name}.jpg"
            number = 2
            while file.exists():
                file = target / f"{name}-{number}.jpg"
                number += 1
            subprocess.run(["sips", "-s", "format", "jpeg", "-Z", "1200", str(source), "--out", str(file)], capture_output=True)
            if file.exists():
                found.setdefault(identifier, []).append(file)
    return found


def main():
    base = pathlib.Path(sys.argv[1])
    report = base / "report"
    failed = []
    second = []
    lines = []
    broken = False
    for app in sys.argv[2:]:
        bundle = base / f"{app}.xcresult"
        text = tool("get", "test-results", "tests", "--path", str(bundle)) if bundle.exists() else None
        tests = list(cases(json.loads(text).get("testNodes", []))) if text else []
        if not tests:
            broken = True
            log = (base / f"{app}.log").read_text(errors="replace").splitlines()
            errors = list(dict.fromkeys(line for line in log if "error:" in line))[:40]
            lines += [f"## {app}: no test ran", "", "```", *(errors or log[-40:]), "```", ""]
            continue
        images = report / app
        images.mkdir(parents=True, exist_ok=True)
        shots = pictures(bundle, base / f"{app}-attachments", images)
        passed = sum(node.get("result") == "Passed" for _, node in tests)
        lines += [f"## {app}: {passed} of {len(tests)} passed", "", "| | Test | Time |", "|---|---|---|"]
        for suite, node in tests:
            result = node.get("result", "?")
            mark = {"Passed": "ok", "Failed": "**FAILED**", "Skipped": "skipped"}.get(result, result)
            if result == "Passed" and any(True for _ in messages(node)):
                mark = "ok, 2nd try"
                second.append((app, suite, node))
            lines.append(f"| {mark} | {suite} / {node.get('name', '')} | {node.get('duration', '')} |")
            if result == "Failed":
                failed.append((app, suite, node, shots.get(node.get("nodeIdentifier", "").replace("()", ""), [])))
        lines.append("")
    head = ["# Football Buddy UI tests", ""]
    if failed:
        head += [f"## {len(failed)} failed", ""]
        for app, suite, node, files in failed:
            head += [f"### {app}: {suite} / {node.get('name', '')}", ""]
            head += [f"- {message}" for message in messages(node)]
            head += [f"- ![{file.stem}]({file.relative_to(report).as_posix()})" for file in files if "failure" in file.stem]
            head.append("")
    elif not broken:
        head += ["Every test passed.", ""]
    if second:
        head += [f"## {len(second)} passed only on the second try", ""]
        for app, suite, node in second:
            head += [f"- {app}: {suite} / {node.get('name', '')}: {next(messages(node))}"]
        head.append("")
    (report / "report.md").write_text("\n".join(head + lines))
    print("\n".join(head))
    return 1 if broken else 0


sys.exit(main())
