"""Checks per-version download URLs and the light per-ABI APK for in-app updates."""

import os as _os
import sys as _sys
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
from zipfile import ZipFile

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from fastapi.testclient import TestClient  # noqa: E402

import app.main as main  # noqa: E402
from app.core.config import settings  # noqa: E402
from app.routers import download  # noqa: E402


def apk(path: Path, size: int) -> None:
    with ZipFile(path, "w") as archive:
        archive.writestr("AndroidManifest.xml", b"manifest")
        archive.writestr("classes.dex", b"d" * size)



def main_test() -> None:
    main.log_analytics_event = lambda *a, **k: None
    download.log_analytics_event = lambda *a, **k: None
    with TemporaryDirectory() as directory:
        downloads = Path(directory) / "downloads"
        downloads.mkdir()
        names = ["NIGOH_Family_Android_v9.9.0.apk"]
        apk(downloads / names[0], 2_000_000)
        with patch.object(settings, "STATIC_DIR", directory), patch.object(settings, "BASE_DIR", directory), \
                patch.object(settings, "APK_CANDIDATES", names), patch.object(settings, "APP_VERSION", "9.9.0"), \
                patch.object(settings, "APP_VERSION_CODE", 99):
            c = TestClient(main.app, follow_redirects=False)
            # Ҳар версия суроғаи худро дорад.
            r = c.get("/download/android")
            assert r.status_code == 302 and r.headers["location"] == "/download/android/NIGOH_Family_Android_v9.9.0.apk", r.headers
            r = c.get("/download/android/NIGOH_Family_Android_v9.9.0.apk", headers={"Range": "bytes=0-1"})
            assert r.status_code == 206 and r.content == b"PK", r.status_code
            # Пайванди версияи кӯҳна — ба версияи ҷорӣ, на файли кӯҳна.
            r = c.get("/download/android/NIGOH_Family_Android_v9.8.0.apk")
            assert r.status_code == 302 and r.headers["location"].endswith("v9.9.0.apk")
            # Бе файли сабук — ҳама файли универсалӣ мегиранд.
            r = c.get("/api/mobile/version", params={"current_version_code": 98, "abi": "arm64-v8a"})
            assert r.json()["download_url"].endswith("/download/android"), r.json()
            # Файли сабук барои arm64 пайдо шуд.
            apk(downloads / "NIGOH_Family_Android_v9.9.0_arm64-v8a.apk", 1_200_000)
            r = c.get("/api/mobile/version", params={"current_version_code": 98, "abi": "arm64-v8a"})
            url = r.json()["download_url"]
            assert url.endswith("/download/android/NIGOH_Family_Android_v9.9.0_arm64-v8a.apk"), url
            assert c.get("/download/android/NIGOH_Family_Android_v9.9.0_arm64-v8a.apk").status_code == 200
            for abi in ("", "armeabi-v7a", "x86_64", "../../etc"):
                r = c.get("/api/mobile/version", params={"current_version_code": 98, "abi": abi})
                assert r.json()["download_url"].endswith("/download/android"), (abi, r.json())
            # Файли вайрон (на ZIP) ҳамчун сабук дода намешавад.
            (downloads / "NIGOH_Family_Android_v9.9.0_arm64-v8a.apk").write_bytes(b"x" * 1_500_000)
            r = c.get("/api/mobile/version", params={"current_version_code": 98, "abi": "arm64-v8a"})
            assert r.json()["download_url"].endswith("/download/android"), r.json()
            assert c.get("/download/android/..%2F..%2Fconfig.py").status_code in (302, 404)
    print("ALL DOWNLOAD VARIANT CHECKS PASSED")


if __name__ == "__main__":
    main_test()
