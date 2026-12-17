# -*- coding: utf-8 -*-
import hashlib
import importlib.util
import os

_p = os.path.join(os.path.dirname(__file__), "..", "build", "check_release.py")
_spec = importlib.util.spec_from_file_location("check_release", _p)
cr = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cr)


def test_app_ver():
    assert cr.app_ver('x\n#define AppVer "1.8.1"\ny') == "1.8.1"


def test_asset_names():
    assert cr.asset_names("1.8.1") == (
        "14th_ua-MiniModpack-Setup-1.8.1.exe", "14th_ua-MiniModpack-Setup-1.8.1.exe.sha256")


def test_sidecar_compare(tmp_path):
    exe = tmp_path / "a.exe"
    exe.write_bytes(b"data")
    side = tmp_path / "a.exe.sha256"
    side.write_text(hashlib.sha256(b"data").hexdigest().upper() + "\n")
    assert cr.sidecar_ok(str(exe), str(side))
    side.write_text("0" * 64)
    assert not cr.sidecar_ok(str(exe), str(side))
