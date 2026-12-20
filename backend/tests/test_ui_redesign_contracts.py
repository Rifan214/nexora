from __future__ import annotations

from fastapi.testclient import TestClient

from app.core.exceptions import APIError
from app.main import create_app
from app.models.job import JobStatus
from app.services.job_manager import JobManager
from app.services.websocket_manager import build_job_update_message


def test_list_platforms_returns_all_nine_capabilities() -> None:
    app = create_app()
    with TestClient(app) as client:
        response = client.get("/platforms")

    assert response.status_code == 200
    payload = response.json()
    assert payload["success"] is True

    items = payload["data"]
    assert [item["id"] for item in items] == [
        "youtube",
        "tiktok",
        "twitter",
        "instagram",
        "facebook",
        "reddit",
        "hanime",
        "danbooru",
        "rule34video",
    ]

    by_id = {item["id"]: item for item in items}
    assert by_id["twitter"]["auth_mode"] == "user_session"
    assert by_id["twitter"]["auth_header"] == "X-Session-ID"
    assert [f["name"] for f in by_id["twitter"]["auth_fields"]] == ["auth_token", "ct0"]

    assert by_id["tiktok"]["auth_mode"] == "user_session"
    assert by_id["tiktok"]["supports_playlist"] is False
    assert by_id["tiktok"]["auth_header"] == "TikTok-Session-ID"

    assert by_id["instagram"]["auth_mode"] == "user_session"
    assert by_id["instagram"]["auth_header"] == "Instagram-Session-ID"

    assert by_id["facebook"]["auth_mode"] == "server_env"
    assert by_id["reddit"]["auth_mode"] == "server_env"
    assert by_id["youtube"]["auth_mode"] == "none"
    assert by_id["youtube"]["supports_playlist"] is True


def test_api_error_handler_emits_structured_auth_hints_only_when_applicable() -> None:
    app = create_app()

    @app.get("/_test/error/{code}")
    def raise_test_error(code: str, details: str = "Error details") -> None:
        raise APIError(code=code, message=details, details=details, status_code=422)

    with TestClient(app) as client:
        x_resp = client.get("/_test/error/X_MEDIA_NOT_AVAILABLE")
        assert x_resp.status_code == 422
        assert x_resp.json()["error"]["platform"] == "twitter"
        assert x_resp.json()["error"]["action_hint"] == "import_session"

        tt_resp = client.get("/_test/error/TIKTOK_LOGIN_REQUIRED")
        assert tt_resp.json()["error"]["platform"] == "tiktok"
        assert tt_resp.json()["error"]["action_hint"] == "import_session"

        ig_resp = client.get("/_test/error/INSTAGRAM_MEDIA_NOT_AVAILABLE")
        assert ig_resp.json()["error"]["platform"] == "instagram"
        assert ig_resp.json()["error"]["action_hint"] == "import_session"

        expired_resp = client.get(
            "/_test/error/SESSION_EXPIRED",
            params={"details": "Instagram authentication session has expired"},
        )
        assert expired_resp.json()["error"]["platform"] == "instagram"
        assert expired_resp.json()["error"]["action_hint"] == "reconnect_session"

        generic_resp = client.get("/_test/error/UNSUPPORTED_URL")
        generic_err = generic_resp.json()["error"]
        assert "platform" not in generic_err
        assert "action_hint" not in generic_err


def test_job_telemetry_updates_and_preserves_clean_initial_payload() -> None:
    manager = JobManager()
    job = manager.create_job(
        media_url="https://www.youtube.com/watch?v=telemetry",
        platform="youtube",
    )

    initial_msg = build_job_update_message(job)
    assert initial_msg == {
        "job_id": str(job.job_id),
        "status": JobStatus.pending.value,
        "progress": 0,
        "download_url": None,
        "error": None,
    }

    updated = manager.update_progress(
        job.job_id,
        35,
        stage="downloading",
        downloaded_bytes=3_500_000,
        total_bytes=10_000_000,
        speed_bps=1_250_000.0,
        eta_seconds=5,
    )
    progress_msg = build_job_update_message(updated)
    assert progress_msg["stage"] == "downloading"
    assert progress_msg["downloaded_bytes"] == 3_500_000
    assert progress_msg["total_bytes"] == 10_000_000
    assert progress_msg["speed_bps"] == 1_250_000.0
    assert progress_msg["eta_seconds"] == 5

    staged = manager.update_stage(job.job_id, stage="muxing")
    assert staged.progress == 35
    assert staged.stage == "muxing"
    assert staged.speed_bps is None
    assert staged.eta_seconds is None
    staged_msg = build_job_update_message(staged)
    assert staged_msg["stage"] == "muxing"
    assert "speed_bps" not in staged_msg
    assert "eta_seconds" not in staged_msg

    completed = manager.mark_completed(job.job_id)
    completed_msg = build_job_update_message(completed)
    assert "stage" not in completed_msg
    assert "speed_bps" not in completed_msg
