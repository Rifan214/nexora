from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.api.dependencies import (
    get_instagram_user_session_store,
    get_tiktok_user_session_store,
    get_x_user_session_store,
)
from app.api.routes.media import get_media_service
from app.core.exceptions import APIError
from app.main import create_app
from app.models.instagram_auth import InstagramAuthSession, InstagramAuthStatus
from app.models.tiktok_auth import TikTokAuthSession, TikTokAuthStatus
from app.models.x_auth import XAuthSession, XAuthStatus


class _FailingMediaService:
    def __init__(self, error: APIError) -> None:
        self._error = error

    def get_metadata(self, *args, **kwargs):  # type: ignore[no-untyped-def]
        raise self._error


class _StaticSessionStore:
    def __init__(self, session: object) -> None:
        self._session = session

    def get_session(self, session_id: str) -> object:
        return self._session


def test_error_taxonomy_covers_all_seven_categories() -> None:
    app = create_app()

    @app.get("/_test/tax/{code}")
    def raise_tax(code: str, status_code: int = 400, details: str = "Details") -> None:
        raise APIError(code=code, message=details, details=details, status_code=status_code)

    with TestClient(app) as client:
        cases = [
            ("INVALID_X_URL", 422, "invalid_url"),
            ("INSTAGRAM_MEDIA_NOT_AVAILABLE", 422, "auth_required"),
            ("SESSION_EXPIRED", 401, "session_expired"),
            ("RULE34VIDEO_MEDIA_NOT_AVAILABLE", 404, "media_unavailable"),
            ("RULE34VIDEO_UNSUPPORTED_MEDIA", 422, "unsupported_media"),
            ("RATE_LIMITED", 429, "rate_limited"),
            ("YTDLP_EXTRACTION_ERROR", 502, "platform_unavailable"),
        ]
        for code, status_code, expected_category in cases:
            resp = client.get(
                f"/_test/tax/{code}",
                params={"status_code": status_code, "details": "Upstream issue"},
            )
            assert resp.status_code == status_code
            err = resp.json()["error"]
            assert err["category"] == expected_category


def test_authenticated_instagram_failure_hides_import_hint_and_reports_unavailable() -> None:
    app = create_app()
    fake_session = InstagramAuthSession(
        session_id="a1b2c3d4e5f60718293a4b5c6d7e8f90",
        status=InstagramAuthStatus.AVAILABLE,
        authenticated=True,
        cookie_file_path="unused.txt",
        expires_at=datetime.now(timezone.utc) + timedelta(hours=2),
    )
    app.dependency_overrides[get_instagram_user_session_store] = lambda: _StaticSessionStore(fake_session)
    app.dependency_overrides[get_media_service] = lambda: _FailingMediaService(
        APIError(
            code="INSTAGRAM_MEDIA_NOT_AVAILABLE",
            message="Guest blocked",
            details="Instagram Reel requires cookies or is unavailable.",
            status_code=422,
        )
    )

    with TestClient(app) as client:
        resp = client.post(
            "/media/info",
            json={"url": "https://www.instagram.com/reel/DeletedPost99/"},
            headers={"Instagram-Session-ID": "a1b2c3d4e5f60718293a4b5c6d7e8f90"},
        )

    assert resp.status_code == 422
    err = resp.json()["error"]
    assert err["authenticated"] is True
    assert err["category"] == "media_unavailable"
    assert err["platform"] == "instagram"
    assert "action_hint" not in err
    assert "session is active" in err["details"].lower()


def test_guest_instagram_failure_requests_import_session_with_auth_required() -> None:
    app = create_app()
    app.dependency_overrides[get_media_service] = lambda: _FailingMediaService(
        APIError(
            code="INSTAGRAM_MEDIA_NOT_AVAILABLE",
            message="Login required",
            details="Instagram Reel requires login.",
            status_code=422,
        )
    )

    with TestClient(app) as client:
        resp = client.post(
            "/media/info",
            json={"url": "https://www.instagram.com/reel/DfCTfXHIReu/"},
        )

    assert resp.status_code == 422
    err = resp.json()["error"]
    assert err["authenticated"] is False
    assert err["category"] == "auth_required"
    assert err["action_hint"] == "import_session"
    assert err["platform"] == "instagram"


def test_authenticated_x_and_tiktok_upstream_errors_clear_import_hint() -> None:
    app = create_app()
    x_session = XAuthSession(
        session_id="11112222333344445555666677778888",
        status=XAuthStatus.AVAILABLE,
        authenticated=True,
        cookie_file_path="unused.txt",
        expires_at=datetime.now(timezone.utc) + timedelta(hours=2),
    )
    tt_session = TikTokAuthSession(
        session_id="99990000aaaabbbbccccddddeeeeffff",
        status=TikTokAuthStatus.AVAILABLE,
        authenticated=True,
        cookie_file_path="unused.txt",
        expires_at=datetime.now(timezone.utc) + timedelta(hours=2),
    )
    app.dependency_overrides[get_x_user_session_store] = lambda: _StaticSessionStore(x_session)
    app.dependency_overrides[get_tiktok_user_session_store] = lambda: _StaticSessionStore(tt_session)

    app.dependency_overrides[get_media_service] = lambda: _FailingMediaService(
        APIError(
            code="X_EXTRACTION_UNAVAILABLE",
            message="Upstream error",
            details="X returned 503",
            status_code=502,
        )
    )
    with TestClient(app) as client:
        x_resp = client.post(
            "/media/info",
            json={"url": "https://x.com/user/status/1234567890"},
            headers={"X-Session-ID": "11112222333344445555666677778888"},
        )

    assert x_resp.status_code == 502
    x_err = x_resp.json()["error"]
    assert x_err["authenticated"] is True
    assert x_err["category"] == "platform_unavailable"
    assert "action_hint" not in x_err

    app.dependency_overrides[get_media_service] = lambda: _FailingMediaService(
        APIError(
            code="TIKTOK_LOGIN_REQUIRED",
            message="Video unavailable",
            details="Video unavailable",
            status_code=403,
        )
    )
    with TestClient(app) as client:
        tt_resp = client.post(
            "/media/info",
            json={"url": "https://www.tiktok.com/@user/video/7419000000000000000"},
            headers={"TikTok-Session-ID": "99990000aaaabbbbccccddddeeeeffff"},
        )

    assert tt_resp.status_code == 403
    tt_err = tt_resp.json()["error"]
    assert tt_err["authenticated"] is True
    assert tt_err["category"] == "media_unavailable"
    assert "action_hint" not in tt_err
