# -*- coding: utf-8 -*-
"""Release contract check (stdlib only).

  check_release.py --pre  v1.8.1   tag == v<AppVer>, clean HEAD, exe + .sha256 sidecar in dist/
  check_release.py --post v1.8.1   the published GitHub release carries both assets
"""
import hashlib
import json
import os
import re
import subprocess
import sys

_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def app_ver(iss_text):
    return re.search(r'^#define AppVer\s+"([^"]+)"', iss_text, re.M).group(1)


def asset_names(ver):
    exe = "14th_ua-MiniModpack-Setup-%s.exe" % ver
    return exe, exe + ".sha256"


def sidecar_ok(exe_path, sidecar_path):
    with open(exe_path, "rb") as fh:
        want = hashlib.sha256(fh.read()).hexdigest()
    with open(sidecar_path, "r", encoding="utf-8") as fh:
        return fh.read().split()[0].lower() == want


def _ver_of_tag(tag):
    with open(os.path.join(_ROOT, "installer", "modpack-setup.iss"), encoding="utf-8") as fh:
        ver = app_ver(fh.read())
    assert tag == "v" + ver, "tag %s != v%s (AppVer)" % (tag, ver)
    return ver


def pre(tag):
    ver = _ver_of_tag(tag)
    dirty = subprocess.check_output(["git", "status", "--porcelain"], cwd=_ROOT, text=True)
    assert not dirty.strip(), "working tree not clean:\n" + dirty
    exe, side = (os.path.join(_ROOT, "dist", n) for n in asset_names(ver))
    assert os.path.isfile(exe), "missing " + exe
    assert os.path.isfile(side), "missing " + side
    assert sidecar_ok(exe, side), "sidecar sha256 does not match the exe"


def post(tag):
    _ver_of_tag(tag)
    out = subprocess.check_output(["gh", "release", "view", tag, "--json", "assets"], cwd=_ROOT, text=True)
    have = {a["name"] for a in json.loads(out)["assets"]}
    missing = set(asset_names(tag[1:])) - have
    assert not missing, "release lacks assets: %s" % sorted(missing)


if __name__ == "__main__":
    mode, tag = sys.argv[1], sys.argv[2]
    {"--pre": pre, "--post": post}[mode](tag)
    print("OK %s %s" % (mode, tag))
