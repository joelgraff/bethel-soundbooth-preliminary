"""Soundbooth dashboard backend — FastAPI app.

Run with: uvicorn app.main:app --host <host> --port <port>
(the soundbooth-dashboard.service unit in dashboard/systemd/ does this).

Scope: PIN auth, health/services/logs (read), restart/start/stop (write,
allowlisted + confirm-gated), board recording, livestream schedule. (The AI
chat panel and its /ws/agent bridge were retired 2026-11-18.)
"""
from __future__ import annotations

from pathlib import Path
from typing import Optional

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.responses import FileResponse, Response
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from starlette.middleware.sessions import SessionMiddleware

from . import agent_tools
from . import docs_editor
from . import signal_chain as signal_chain_mod
from . import livestream_schedule as schedule_mod
from . import ptz as ptz_mod
from . import atem_record as atem_record_mod
from . import stream_audio as stream_audio_mod
from . import capture_watch as capture_watch_mod
from . import camera_watch as camera_watch_mod
from . import recording as recording_mod
from . import podcast as podcast_mod
from .auth import check_local_token, check_pin, require_session
from .calibrate import CalibrationError
from .config import load_settings
from . import health as health_mod
from .health import HealthCheckError
from .systemctl_client import SystemctlError, get_status as unit_status
from .units import ActionNotAllowedError, UnknownUnitError, load_groups, load_quick_actions

settings = load_settings()

app = FastAPI(title="Soundbooth Dashboard")
app.add_middleware(SessionMiddleware, secret_key=settings.session_secret or "dev-only-insecure-secret")


@app.middleware("http")
async def _invalidate_health_after_writes(request: Request, call_next):
    # /api/health is served from a shared cache (see app/health.py). Any write
    # action (restart/start/stop, recording, schedule, ...) can change what the
    # health check reports, and the UI reloads health right after one, so the
    # next request must run fresh.
    response = await call_next(request)
    if (
        request.method in ("POST", "PUT", "DELETE")
        and request.url.path.startswith("/api/")
        and not request.url.path.startswith(("/api/login", "/api/logout"))
        and response.status_code < 400
    ):
        health_mod.invalidate_health_cache()
    return response


class LoginBody(BaseModel):
    pin: str


class LocalLoginBody(BaseModel):
    token: str


class ConfirmableActionBody(BaseModel):
    confirm_token: Optional[str] = None


@app.post("/api/login")
def login(body: LoginBody, request: Request):
    if not check_pin(settings.pin, body.pin):
        raise HTTPException(status_code=401, detail="incorrect PIN")
    request.session["authenticated"] = True
    return {"ok": True}


@app.post("/api/login/local")
def login_local(body: LocalLoginBody, request: Request):
    # Bootstrap for the booth PC's own dashboard-viewer window only — see
    # auth.py's module docstring for why this isn't an IP check.
    if not check_local_token(settings.local_token, body.token):
        raise HTTPException(status_code=401, detail="invalid local token")
    request.session["authenticated"] = True
    return {"ok": True}


@app.post("/api/logout")
def logout(request: Request):
    request.session.clear()
    return {"ok": True}


@app.get("/api/session")
def api_session(request: Request):
    # Deliberately public (no require_session) — this is how the frontend
    # asks "am I logged in?" without tripping the same 401-redirect the
    # other /api/* routes use.
    return {"authenticated": bool(request.session.get("authenticated"))}


@app.get("/api/health")
def api_health(_: None = Depends(require_session)):
    try:
        return health_mod.get_health_status_cached(settings.health_script)
    except HealthCheckError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.get("/api/services")
def api_services(_: None = Depends(require_session)):
    return {
        "groups": load_groups(settings.manifest_path),
        "quick_actions": load_quick_actions(settings.manifest_path),
        "services": agent_tools.list_services(manifest_path=settings.manifest_path),
    }


@app.get("/api/services/{unit}/logs")
def api_service_logs(unit: str, lines: int = 50, _: None = Depends(require_session)):
    try:
        return {"unit": unit, "lines": agent_tools.get_service_log(
            manifest_path=settings.manifest_path, unit=unit, lines=lines
        )}
    except agent_tools.AgentToolError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except SystemctlError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.post("/api/services/{unit}/restart")
def api_restart(unit: str, _: None = Depends(require_session)):
    try:
        return agent_tools.restart_service(manifest_path=settings.manifest_path, unit=unit)
    except (UnknownUnitError, ActionNotAllowedError) as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except SystemctlError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


def _handle_start_stop(unit: str, action: str, body: ConfirmableActionBody):
    fn = agent_tools.start_service if action == "start" else agent_tools.stop_service
    try:
        return fn(manifest_path=settings.manifest_path, unit=unit, confirm_token=body.confirm_token)
    except (UnknownUnitError, ActionNotAllowedError) as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except agent_tools.AgentToolError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    except SystemctlError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.post("/api/services/{unit}/start")
def api_start(unit: str, body: ConfirmableActionBody, _: None = Depends(require_session)):
    return _handle_start_stop(unit, "start", body)


@app.post("/api/services/{unit}/stop")
def api_stop(unit: str, body: ConfirmableActionBody, _: None = Depends(require_session)):
    return _handle_start_stop(unit, "stop", body)


@app.get("/api/outputs/{display}")
def api_output_status(display: str, _: None = Depends(require_session)):
    return agent_tools.get_output_status(
        display=display,
        preview_dir=settings.preview_dir,
        max_age_sec=settings.preview_frame_max_age_sec,
    )


@app.get("/api/outputs/{display}/frame.jpg")
def api_output_frame(display: str, _: None = Depends(require_session)):
    status = agent_tools.get_output_status(
        display=display,
        preview_dir=settings.preview_dir,
        max_age_sec=settings.preview_frame_max_age_sec,
    )
    if not status["available"]:
        raise HTTPException(status_code=404, detail=status["reason"])
    # Read once and send those bytes. FileResponse takes the size first and opens the file later; the capture
    # replaces the file every 2 s, so the two could differ ("Content-Length" crashes, 149 in ten days).
    try:
        frame = (settings.preview_dir / agent_tools.PREVIEW_FILES[display]).read_bytes()
    except OSError as exc:
        raise HTTPException(status_code=404, detail="no frame captured yet") from exc
    return Response(
        frame,
        media_type="image/jpeg",
        headers={"Cache-Control": "no-store"},
    )


class CalibrateBody(BaseModel):
    duration: Optional[float] = None


@app.post("/api/calibrate")
def api_calibrate(body: CalibrateBody, _: None = Depends(require_session)):
    kwargs = {"calibrate_script": settings.calibrate_script}
    if body.duration is not None:
        kwargs["duration"] = body.duration
    try:
        return agent_tools.run_calibration(**kwargs)
    except CalibrationError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


class RecordingStartBody(BaseModel):
    channels: list[int]
    name: Optional[str] = None
    split: bool = False


@app.get("/api/recording/status")
def api_recording_status(_: None = Depends(require_session)):
    return recording_mod.get_status()


@app.post("/api/recording/start")
def api_recording_start(body: RecordingStartBody, _: None = Depends(require_session)):
    try:
        return recording_mod.start_recording(
            channels=body.channels,
            name=body.name,
            out_dir=settings.recordings_dir,
            split=body.split,
            max_duration_sec=settings.recording_max_duration_sec,
        )
    except recording_mod.RecordingError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc


@app.post("/api/recording/stop")
def api_recording_stop(_: None = Depends(require_session)):
    try:
        return recording_mod.stop_recording()
    except recording_mod.RecordingError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc


@app.get("/api/recording/list")
def api_recording_list(_: None = Depends(require_session)):
    return {"recordings": recording_mod.list_recordings(out_dir=settings.recordings_dir)}


@app.get("/api/recording/download/{filename}")
def api_recording_download(filename: str, _: None = Depends(require_session)):
    try:
        path = recording_mod.resolve_recording_path(out_dir=settings.recordings_dir, filename=filename)
    except recording_mod.RecordingError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    return FileResponse(path, media_type="audio/wav", filename=path.name)


class ScheduleSetBody(BaseModel):
    schedule: str


class ScheduleOnceBody(BaseModel):
    when: str


class ScheduleArmBody(BaseModel):
    armed: bool


@app.get("/api/stream-audio")
def api_stream_audio(_: None = Depends(require_session)):
    return stream_audio_mod.get_status()


@app.get("/api/capture-health")
def api_capture_health(_: None = Depends(require_session)):
    # Watchdog verdict on ffmpeg-capture (audio wedge / stalled or frozen video + auto-restarts).
    return capture_watch_mod.get_status()


@app.get("/api/camera-watch")
def api_camera_watch(_: None = Depends(require_session)):
    # livestream-camera-watch verdict: camera lost while live (stream kept running in the protected window).
    return camera_watch_mod.get_status()


@app.post("/api/stream-audio/{action}")
def api_stream_audio_control(action: str, _: None = Depends(require_session)):
    try:
        return stream_audio_mod.control(action)
    except stream_audio_mod.StreamAudioError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc


@app.get("/api/atem/recording")
def api_atem_recording(_: None = Depends(require_session)):
    return atem_record_mod.get_status()


@app.post("/api/atem/recording/{action}")
def api_atem_recording_control(action: str, _: None = Depends(require_session)):
    try:
        return atem_record_mod.control(action)
    except atem_record_mod.RecordError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.get("/api/livestream/schedule")
def api_schedule_get(_: None = Depends(require_session)):
    return schedule_mod.get_schedule()


@app.post("/api/livestream/schedule")
def api_schedule_set(body: ScheduleSetBody, _: None = Depends(require_session)):
    try:
        return schedule_mod.set_schedule(
            spec=body.schedule, script=settings.livestream_schedule_script
        )
    except schedule_mod.ScheduleError as exc:
        # 400: an invalid calendar spec is bad input, not a conflicting state.
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/livestream/schedule/once")
def api_schedule_once(body: ScheduleOnceBody, _: None = Depends(require_session)):
    try:
        return schedule_mod.set_once(
            when=body.when, script=settings.livestream_schedule_script
        )
    except schedule_mod.ScheduleError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.delete("/api/livestream/schedule/once")
def api_schedule_once_cancel(_: None = Depends(require_session)):
    try:
        return schedule_mod.cancel_once(script=settings.livestream_schedule_script)
    except schedule_mod.ScheduleError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@app.post("/api/livestream/schedule/arm")
def api_schedule_arm(body: ScheduleArmBody, _: None = Depends(require_session)):
    try:
        return schedule_mod.set_armed(
            armed=body.armed, script=settings.livestream_schedule_script
        )
    except schedule_mod.ScheduleError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


class PtzPowerBody(BaseModel):
    power: str  # "on" | "standby"


class PtzMoveBody(BaseModel):
    direction: str
    speed: int = 8


class PtzZoomPosBody(BaseModel):
    position: int


class PtzZoomBody(BaseModel):
    direction: str
    speed: int = 3


class PtzPresetBody(BaseModel):
    name: str
    slot: int
    save_position: bool = False
    overwrite: bool = False


def _ptz_call(fn, *args, **kwargs):
    """Map camera-side failures to HTTP: standby/bad input 409, unreachable 502."""
    try:
        return fn(*args, **kwargs)
    except ptz_mod.PtzStandbyError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    except ptz_mod.PtzError as exc:
        msg = str(exc)
        unreachable = msg.startswith(("camera unreachable", "camera did not answer", "camera connection"))
        raise HTTPException(status_code=502 if unreachable else 400, detail=msg) from exc


@app.get("/api/ptz/status")
def api_ptz_status(_: None = Depends(require_session)):
    status = ptz_mod.get_status()
    status["presets"] = _ptz_call(ptz_mod.load_presets)
    return status


@app.post("/api/ptz/power")
def api_ptz_power(body: PtzPowerBody, _: None = Depends(require_session)):
    if body.power == "standby":
        # Standby kills the picture of a running stream. Not live = the relay is fully stopped
        # (a reconnecting relay is "activating"); if we can't tell, refuse.
        try:
            state = unit_status("ffmpeg-srt-relay.service").get("active_state")
        except SystemctlError as exc:
            raise HTTPException(status_code=502, detail=f"can't tell if the stream is live: {exc}") from exc
        if state not in ("inactive", "failed"):
            raise HTTPException(
                status_code=409, detail="the livestream is running; press Stop Livestream first"
            )
    return _ptz_call(ptz_mod.set_power, body.power)


@app.post("/api/ptz/move")
def api_ptz_move(body: PtzMoveBody, _: None = Depends(require_session)):
    return _ptz_call(ptz_mod.move, body.direction, body.speed)


@app.post("/api/ptz/zoom")
def api_ptz_zoom(body: PtzZoomBody, _: None = Depends(require_session)):
    return _ptz_call(ptz_mod.zoom, body.direction, body.speed)


@app.post("/api/ptz/zoom/position")
def api_ptz_zoom_position(body: PtzZoomPosBody, _: None = Depends(require_session)):
    return _ptz_call(ptz_mod.zoom_to, body.position)


@app.post("/api/ptz/home")
def api_ptz_home(_: None = Depends(require_session)):
    return _ptz_call(ptz_mod.home)


@app.post("/api/ptz/presets")
def api_ptz_preset_save(body: PtzPresetBody, _: None = Depends(require_session)):
    return _ptz_call(
        ptz_mod.save_preset, body.name, body.slot,
        save_position=body.save_position, overwrite=body.overwrite,
    )


@app.post("/api/ptz/presets/{slot}/recall")
def api_ptz_preset_recall(slot: int, _: None = Depends(require_session)):
    return _ptz_call(ptz_mod.recall_preset, slot)


@app.delete("/api/ptz/presets/{slot}")
def api_ptz_preset_delete(slot: int, _: None = Depends(require_session)):
    return _ptz_call(ptz_mod.delete_preset, slot)


class DocSaveBody(BaseModel):
    content: str
    expected_mtime: Optional[float] = None


@app.get("/api/docs")
def api_docs_list(_: None = Depends(require_session)):
    return {"docs": docs_editor.list_docs(project_dir=settings.project_dir)}


@app.get("/api/docs/{doc_id}")
def api_docs_get(doc_id: str, _: None = Depends(require_session)):
    try:
        return docs_editor.read_doc(project_dir=settings.project_dir, doc_id=doc_id)
    except docs_editor.DocsError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@app.post("/api/docs/{doc_id}")
def api_docs_save(doc_id: str, body: DocSaveBody, _: None = Depends(require_session)):
    try:
        return docs_editor.write_doc(
            project_dir=settings.project_dir,
            doc_id=doc_id,
            content=body.content,
            expected_mtime=body.expected_mtime,
        )
    except docs_editor.DocsConflictError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    except docs_editor.DocsError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@app.get("/api/signal-chain/sheets")
def api_signal_chain_sheets(_: None = Depends(require_session)):
    try:
        return {"sheets": signal_chain_mod.list_sheets(project_dir=settings.project_dir)}
    except signal_chain_mod.SignalChainError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc


@app.get("/api/signal-chain/{sheet_id}/svg")
def api_signal_chain_svg(sheet_id: str, rankdir: str | None = None,
                         _: None = Depends(require_session)):
    # Omitted means "use the sheet's own preferred rankdir" (see render_svg).
    if rankdir is not None and rankdir not in ("TB", "LR"):
        raise HTTPException(status_code=400, detail="rankdir must be TB or LR")
    try:
        svg = signal_chain_mod.render_svg(
            project_dir=settings.project_dir, sheet_id=sheet_id, rankdir=rankdir
        )
    except signal_chain_mod.SignalChainError as exc:
        # 422, not 500: a YAML typo or a bad link reference is the operator's
        # own edit, and the message says exactly which line/reference is wrong.
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return Response(content=svg, media_type="image/svg+xml",
                    headers={"Cache-Control": "no-store"})


# ---- sermon podcast wizard (widget-podcast.html) -------------------------------------------------

def _podcast_call(fn, *args):
    try:
        return fn(*args)
    except podcast_mod.NotFound as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except podcast_mod.PodcastError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc


@app.get("/api/podcast/recordings")
def api_podcast_list(_: None = Depends(require_session)):
    return {"recordings": podcast_mod.list_recordings(), "intros": podcast_mod.intros()}


@app.get("/api/podcast/settings")   # before /api/podcast/{prep_id}, or "settings" would be taken for a recording id
def api_podcast_settings(_: None = Depends(require_session)):
    return podcast_mod.get_settings()


@app.post("/api/podcast/settings")
def api_podcast_settings_set(body: dict, _: None = Depends(require_session)):
    return _podcast_call(podcast_mod.set_settings, body)


@app.post("/api/podcast/open-spotify")
def api_podcast_open_spotify(_: None = Depends(require_session)):
    return _podcast_call(podcast_mod.open_creators)


@app.get("/api/podcast/intros/{name}/audio")
def api_podcast_intro_audio(name: str, _: None = Depends(require_session)):
    return FileResponse(_podcast_call(podcast_mod.intro_file, name))


@app.get("/api/podcast/{prep_id}")
def api_podcast_get(prep_id: str, _: None = Depends(require_session)):
    return _podcast_call(podcast_mod.get, prep_id)


@app.get("/api/podcast/{prep_id}/transcript")
def api_podcast_transcript(prep_id: str, _: None = Depends(require_session)):
    return _podcast_call(podcast_mod.transcript, prep_id)


@app.get("/api/podcast/{prep_id}/audio")
def api_podcast_audio(prep_id: str, _: None = Depends(require_session)):
    path = _podcast_call(podcast_mod.proxy, prep_id)
    if path is None:
        # Being made (about 20 s); the page retries.
        return Response(status_code=202, content="preparing", headers={"Retry-After": "5"})
    return FileResponse(path, media_type="audio/mpeg")


@app.post("/api/podcast/{prep_id}/render")
def api_podcast_render(prep_id: str, body: dict, _: None = Depends(require_session)):
    return _podcast_call(podcast_mod.start_render, prep_id, body)


@app.get("/api/podcast/{prep_id}/render")
def api_podcast_render_state(prep_id: str, _: None = Depends(require_session)):
    _podcast_call(podcast_mod._dir, prep_id)
    return podcast_mod.render_state(prep_id)


@app.get("/api/podcast/{prep_id}/episode.mp3")
def api_podcast_episode(prep_id: str, _: None = Depends(require_session)):
    return FileResponse(_podcast_call(podcast_mod.episode_file, prep_id), media_type="audio/mpeg")


# Mounted last and at "/" so it never shadows the /api or /ws routes above —
# FastAPI/Starlette match routes in registration order, and every explicit
# route was already registered by the time this catch-all mount is added.
# html=True serves static/index.html for "/" and lets a bare "/service.html"
# path resolve without the extension too.
_static_dir = Path(__file__).parent.parent / "static"


class _RevalidatingStaticFiles(StaticFiles):
    """Static files the browser must revalidate (cheap ETag 304) on every load.

    Without a Cache-Control header Chromium caches heuristically, so long-running
    kiosk/widget windows kept serving old HTML/JS after a deploy, even across a
    relaunch of the window.
    """

    async def get_response(self, path, scope):
        response = await super().get_response(path, scope)
        response.headers.setdefault("Cache-Control", "no-cache")
        return response


app.mount("/", _RevalidatingStaticFiles(directory=_static_dir, html=True), name="static")
