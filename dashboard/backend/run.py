"""Entrypoint that binds uvicorn to the host/port from dashboard.conf,
instead of hardcoding them into the systemd unit's ExecStart.
"""
from __future__ import annotations

import os

import uvicorn

from app.config import load_settings


def main() -> None:
    settings = load_settings()
    # access_log=False: every request was logged (INFO) and the cockpit widgets poll every
    # 2-8 s, which produced ~2.6 GB/day in /var/log/syslog and filled the root filesystem
    # (98% on 2026-10-11). Errors and warnings are still logged. Set DASHBOARD_ACCESS_LOG=1
    # to turn request logging back on while debugging.
    uvicorn.run("app.main:app", host=settings.host, port=settings.port,
                access_log=bool(os.environ.get("DASHBOARD_ACCESS_LOG")))


if __name__ == "__main__":
    main()
