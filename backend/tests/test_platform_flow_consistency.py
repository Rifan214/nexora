from __future__ import annotations

from datetime import UTC, datetime, timedelta
from pathlib import Path
from unittest.mock import MagicMock

import pytest
from fastapi.testclient import TestClient

from app.api.dependencies import (
    get_instagram_user_session_store,
    get_x_user_session_store,
)
from app.api.routes.media import get_media_service
from app.core.exceptions import APIError
from app.main import create_app
from app.models.media import PlaylistItem, PlaylistMetadata
from app.services.instagram_user_session_store import EphemeralInstagramUserSessionStore
from app.services.media_service import MediaService
from app.services.x_user_session_store import EphemeralXUserSessionStore


def test_normalize_source_url_canonicalizes_danbooru_directly() -> None:
    url = "https://danbooru.donmai.us/posts/11766677/?q=animated_gif&utm_source=share"
    normalized = MediaService._normalize_source_url(url)
    assert normalized == "https://danbooru.donmai.us/posts/11766677"


def test_reddit_empty_formats_raises_media_not_available() -> None:
    service = MediaService()
    info = {
        "id": "reddit_empty_1",
        "title": "Text only Reddit post",
        "extractor": "reddit",
        "extractor_key": "Reddit",
        "formats": [],
    }

    with pytest.raises(APIError) as exc_info:
        service._ensure_platform_media_is_downloadable(info, "reddit")

    assert exc_info.value.code == "REDDIT_MEDIA_NOT_AVAILABLE"
    assert exc_info.value.status_code == 422


def test_reddit_empty_formats_triggers_authenticated_fallback(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    cookie_file = tmp_path / "reddit_cookies.txt"
    cookie_file.write_text("# Netscape HTTP Cookie File\n", encoding="utf-8")

    service = MediaService()
    guest_info = {
        "id": "reddit_auth_1",
        "title": "Restricted Reddit post",
        "extractor": "reddit",
        "extractor_key": "Reddit",
        "formats": [],
    }
    auth_info = {
        "id": "reddit_auth_1",
        "title": "Restricted Reddit post",
        "extractor": "reddit",
        "extractor_key": "Reddit",
        "formats": [
            {
                "format_id": "dash-720",
                "ext": "mp4",
                "vcodec": "avc1.4d401f",
                "acodec": "mp4a.40.2",
                "width": 1280,
                "height": 720,
            }
        ],
    }

    calls: list[Path | None] = []

    def fake_extract(url: str, *, cookie_file: Path | None = None) -> dict:
        calls.append(cookie_file)
        return guest_info if cookie_file is None else auth_info

    monkeypatch.setattr(service, "_extract_info", fake_extract)
    monkeypatch.setattr(service, "_reddit_auth_cookie_file", lambda: cookie_file)

    metadata = service.get_metadata(
        "https://www.reddit.com/r/videos/comments/abc123/test_post/"
    )

    assert calls == [None, cookie_file]
    assert metadata.platform == "reddit"
    assert [q.height for q in metadata.video_qualities] == [720]


@pytest.mark.parametrize(
    ("url", "expected_code"),
    [
        ("https://hanime.tv/videos/hentai/example-1", "HANIME_PLAYLIST_NOT_SUPPORTED"),
        ("https://danbooru.donmai.us/posts/11766677", "DANBOORU_PLAYLIST_NOT_SUPPORTED"),
        ("https://danbooru.donmai.us/pools/123", "DANBOORU_PLAYLIST_NOT_SUPPORTED"),
        (
            "https://rule34video.com/video/4667334/example-video/",
            "RULE34VIDEO_PLAYLIST_NOT_SUPPORTED",
        ),
        (
            "https://rule34video.com/playlists/123/",
            "RULE34VIDEO_PLAYLIST_NOT_SUPPORTED",
        ),
    ],
)
def test_playlist_metadata_rejects_single_item_platforms_without_ytdlp(
    monkeypatch: pytest.MonkeyPatch,
    url: str,
    expected_code: str,
) -> None:
    service = MediaService()
    monkeypatch.setattr(
        service,
        "_extract_playlist_info",
        lambda *args, **kwargs: (_ for _ in ()).throw(
            AssertionError("yt-dlp playlist extraction should not be called")
        ),
    )

    with pytest.raises(APIError) as exc_info:
        service.get_playlist_metadata(url)

    assert exc_info.value.code == expected_code
    assert exc_info.value.status_code == 501


def test_playlist_info_route_forwards_sessions_and_supports_guest(
    tmp_path: Path,
) -> None:
    ig_store = EphemeralInstagramUserSessionStore(
        storage_dir=tmp_path / "ig",
        cleanup_on_startup=True,
    )
    x_store = EphemeralXUserSessionStore(
        storage_dir=tmp_path / "x",
        cleanup_on_startup=True,
    )
    ig_session = ig_store.create_session(sessionid="ig_cookie_val_123")
    x_session = x_store.create_session(
        auth_token="x_auth_token_123",
        ct0="x_ct0_token_123",
    )

    mock_service = MagicMock(spec=MediaService)
    mock_service.get_playlist_metadata.return_value = PlaylistMetadata(
        title="Sample Playlist",
        total_count=1,
        items=[
            PlaylistItem(
                title="Item 1",
                webpage_url="https://www.instagram.com/reel/ABC123/",
            )
        ],
    )

    app = create_app()
    app.dependency_overrides[get_media_service] = lambda: mock_service
    app.dependency_overrides[get_instagram_user_session_store] = lambda: ig_store
    app.dependency_overrides[get_x_user_session_store] = lambda: x_store

    try:
        with TestClient(app) as client:
            # 1. Guest request without session headers
            guest_resp = client.post(
                "/media/playlist/info",
                json={"url": "https://www.youtube.com/playlist?list=PLtest"},
            )
            assert guest_resp.status_code == 200
            mock_service.get_playlist_metadata.assert_called_with(
                "https://www.youtube.com/playlist?list=PLtest"
            )

            # 2. Instagram-Session-ID forwarded
            mock_service.get_playlist_metadata.reset_mock()
            ig_resp = client.post(
                "/media/playlist/info",
                json={"url": "https://www.instagram.com/p/C123456/"},
                headers={"Instagram-Session-ID": ig_session.session_id},
            )
            assert ig_resp.status_code == 200
            mock_service.get_playlist_metadata.assert_called_once_with(
                "https://www.instagram.com/p/C123456/",
                auth_source="user_session",
                auth_session_id=ig_session.session_id,
            )

            # 3. X-Session-ID forwarded
            mock_service.get_playlist_metadata.reset_mock()
            x_resp = client.post(
                "/media/playlist/info",
                json={"url": "https://x.com/user/status/1234567890"},
                headers={"X-Session-ID": x_session.session_id},
            )
            assert x_resp.status_code == 200
            mock_service.get_playlist_metadata.assert_called_once_with(
                "https://x.com/user/status/1234567890",
                auth_source="user_session",
                auth_session_id=x_session.session_id,
            )

            # 4. Unknown session ID rejected with 404
            missing_resp = client.post(
                "/media/playlist/info",
                json={"url": "https://www.instagram.com/p/C123456/"},
                headers={"Instagram-Session-ID": "nonexistent_session_id_123"},
            )
            assert missing_resp.status_code == 404

            # 5. Expired session rejected with 401
            expired_session = ig_store.create_session(sessionid="ig_expired_val")
            stored = ig_store.get_session(expired_session.session_id)
            stored.expires_at = datetime.now(UTC) - timedelta(minutes=5)
            expired_resp = client.post(
                "/media/playlist/info",
                json={"url": "https://www.instagram.com/p/C123456/"},
                headers={"Instagram-Session-ID": expired_session.session_id},
            )
            assert expired_resp.status_code == 401
    finally:
        app.dependency_overrides.clear()
