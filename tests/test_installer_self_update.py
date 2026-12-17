# -*- coding: utf-8 -*-
"""Static guard on the installer's GitHub self-update check: it must stay in
(every 14th_ua installer self-updates), only run a download whose SHA-256
matches the release's <asset>.sha256 sidecar, and the build must write that
sidecar. Reads the source text -- no Inno Setup compiler needed.
"""
import os

_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def _read(*parts):
    with open(os.path.join(_ROOT, *parts), "r", encoding="utf-8") as fh:
        return fh.read()


def test_iss_self_update_verifies_sha256():
    iss = _read("installer", "modpack-setup.iss")
    assert '#define RepoName      "mini-modpack"' in iss
    assert '#define SetupBaseName "14th_ua-MiniModpack-Setup"' in iss
    assert "releases.atom" in iss
    code = iss[iss.index("[Code]"):]
    assert "function DownloadAndRun" in code
    body = code[code.index("function DownloadAndRun"):]
    body = body[:body.index("\nend;")]
    # the verify guard must come before anything is launched
    assert "if not VerifyDownloadedSha256(" in body
    assert body.index("if not VerifyDownloadedSha256(") < body.index("Exec(")
    assert "GetSHA256OfFile(" in code
    assert "Url + '.sha256'" in code
    assert "MaybeOfferUpdate()" in code[code.index("function NextButtonClick"):]
    assert "YAGNI" not in iss


def test_build_writes_sha256_sidecar():
    ps1 = _read("installer", "build_installer.ps1")
    assert "System.Security.Cryptography.SHA256" in ps1
    assert '.sha256"' in ps1
