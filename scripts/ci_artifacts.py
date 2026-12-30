#!/usr/bin/env python3
"""ci_artifacts.py — list CI runs / download a run's artifacts for File Florist.

Usage:
  ci_artifacts.py list [--all]            latest 20 runs (ids, status, commit, date)
  ci_artifacts.py jobs RUN_ID             job + step conclusions of a run
  ci_artifacts.py log RUN_ID [JOB]        the log of a job (default: build)
  ci_artifacts.py get RUN_ID OUTDIR       every artifact of the run, unzipped under OUTDIR
  ci_artifacts.py dispatch [REF]         start the (manual-only) workflow on REF (default main)
  ci_artifacts.py dispatch-codegen [REF]  start the Codegen Probe workflow (codegen/*.swift)

The GitHub token is read from the remote URL in git config (never stored in the
repository). Artifact zips are fetched with curl -L because the 302 to the blob
store must not carry the Authorization header (urllib forwards it → 401).
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
import zipfile

REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
REPO = os.path.abspath(REPO)
WORKFLOW = "465387575"  # "macOS Build & Test"


def token():
    url = subprocess.run(["git", "-C", REPO, "config", "--get", "remote.origin.url"],
                        capture_output=True, text=True).stdout.strip()
    m = re.match(r"https://([^@]+)@github\.com/([^/]+/[^/]+?)(\.git)?/?$", url)
    if m:
        return m.group(1).split(":")[-1], m.group(2)  # heicfast:ghp_… → the part after the colon
    # the token lives outside the repo: FF_TOKEN env or /tmp/ff-token (mode 600)
    tok = os.environ.get("FF_TOKEN")
    if not tok and os.path.exists("/tmp/ff-token"):
        tok = open("/tmp/ff-token").read().strip()
    if not tok:
        sys.exit("no token (remote url, FF_TOKEN, /tmp/ff-token)")
    return tok, "heicfast/FileFlorist-reconstructed"


def api(path, tok):
    req = urllib.request.Request(f"https://api.github.com/repos/{path}",
                                 headers={"Authorization": f"Bearer {tok}",
                                          "Accept": "application/vnd.github+json",
                                          "User-Agent": "fileflorist-tools"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return
    tok, repo = token()
    base = f"{repo}/actions"
    cmd = sys.argv[1]
    if cmd == "list":
        runs = api(f"{base}/runs?per_page=20", tok)["workflow_runs"]
        for r in runs:
            print(r["id"], r["status"], r["conclusion"], r["head_sha"][:7],
                  r["created_at"], r["display_title"][:60])
    elif cmd == "jobs":
        for j in api(f"{base}/runs/{sys.argv[2]}/jobs?per_page=50", tok)["jobs"]:
            print(j["id"], j["name"], j["conclusion"])
            for s in j["steps"]:
                if s["conclusion"] not in ("success", "skipped", None):
                    print("   step", s["number"], s["name"], s["conclusion"])
    elif cmd == "log":
        run = sys.argv[2]
        want = sys.argv[3] if len(sys.argv) > 3 else "build"
        for j in api(f"{base}/runs/{run}/jobs?per_page=50", tok)["jobs"]:
            if j["name"] != want:
                continue
            # the logs endpoint 302s to the blob store: urllib forwards the
            # Authorization header there and gets 401, so fetch with curl -L
            # (curl drops the header on the cross-host redirect) as `get` does.
            out = os.path.join("/tmp/ci", "logs", f"{j['id']}.log")
            os.makedirs(os.path.dirname(out), exist_ok=True)
            if not os.path.exists(out) or os.path.getsize(out) < 200:
                subprocess.run(["curl", "-sL", "-H", f"Authorization: Bearer {tok}",
                                "-A", "fileflorist-tools", "-o", out,
                                f"https://api.github.com/repos/{repo}/actions/jobs/{j['id']}/logs"],
                               check=True)
            data = open(out, encoding="utf-8", errors="replace").read()
            if len(sys.argv) > 4:
                data = "\n".join(l for l in data.splitlines() if re.search(sys.argv[4], l))
            sys.stdout.write(data)
    elif cmd in ("dispatch", "dispatch-codegen"):
        # the workflow is workflow_dispatch ONLY (pushes never trigger it):
        # start a run on the given ref (default main) and print its id once listed
        # dispatch-codegen starts "codegen.yml" (Codegen Probe: codegen/*.swift at -O)
        ref = sys.argv[2] if len(sys.argv) > 2 else "main"
        wf = WORKFLOW if cmd == "dispatch" else "codegen.yml"
        req = urllib.request.Request(f"https://api.github.com/repos/{repo}/actions/workflows/{wf}/dispatches",
                                     data=json.dumps({"ref": ref}).encode(), method="POST",
                                     headers={"Authorization": f"Bearer {tok}", "Accept": "application/vnd.github+json",
                                              "User-Agent": "fileflorist-tools"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                print("dispatched", ref, r.status)
        except urllib.error.HTTPError as e:
            print("dispatch failed", e.code, e.read().decode("utf-8", "replace")[:300])
    elif cmd == "get":
        run, out = sys.argv[2], os.path.abspath(sys.argv[3])
        os.makedirs(out, exist_ok=True)
        arts = api(f"{base}/runs/{run}/artifacts?per_page=50", tok)["artifacts"]
        for a in arts:
            if a["expired"]:
                print("expired:", a["name"])
                continue
            z = os.path.join(out, a["name"] + ".zip")
            if not os.path.exists(z) or os.path.getsize(z) != a["size_in_bytes"]:
                subprocess.run(["curl", "-sL", "-H", f"Authorization: Bearer {tok}",
                                "-o", z, a["archive_download_url"]], check=True)
            d = os.path.join(out, a["name"])
            os.makedirs(d, exist_ok=True)
            with zipfile.ZipFile(z) as zf:
                zf.extractall(d)
            print(a["name"], "->", d, a["size_in_bytes"], "bytes")
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
