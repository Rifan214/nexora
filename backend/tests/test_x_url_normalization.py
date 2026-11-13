from __future__ import annotations

from unittest.mock import MagicMock
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient

from app.api.routes.media import get_media_service
from app.core.exceptions import APIError
from app.main import create_app
from app.models.requests import MediaDownloadRequest
from app.services.media_service import MediaService
from app.utils.platforms import (
    detect_platform_from_url,
    is_x_status_url,
    normalize_media_url,
    normalize_x_url,
)


# ============================================================================
# 1. URL Normalization Unit Tests
# ============================================================================


def test_standard_x_status_url() -> None:
    url = "https://x.com/beaski1chan/status/2120847719077949487"
    assert is_x_status_url(url) is True
    assert normalize_x_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"


def test_url_with_video_1_suffix() -> None:
    url = "https://x.com/beaski1chan/status/2120847719077949487/video/1"
    assert is_x_status_url(url) is True
    assert normalize_x_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"


def test_url_with_video_2_suffix() -> None:
    url = "https://x.com/beaski1chan/status/2120847719077949487/video/2"
    assert is_x_status_url(url) is True
    assert normalize_x_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"


def test_url_with_query_parameters() -> None:
    url = "https://x.com/beaski1chan/status/2120847719077949487?s=20&t=456abc"
    assert is_x_status_url(url) is True
    assert normalize_x_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"


def test_url_with_both_media_suffix_and_query_parameters() -> None:
    # Target URL A from bug report
    url = "https://x.com/beaski1chan/status/2120847719077949487/video/1?a=20VSUzUom472wzBR0UA&s=19"
    assert is_x_status_url(url) is True
    assert normalize_x_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"


def test_url_with_trailing_slash() -> None:
    url1 = "https://x.com/beaski1chan/status/2120847719077949487/"
    url2 = "https://x.com/beaski1chan/status/2120847719077949487/video/1/"
    assert normalize_x_url(url1) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_x_url(url2) == "https://x.com/beaski1chan/status/2120847719077949487"


def test_url_with_fragment() -> None:
    url = "https://x.com/beaski1chan/status/2120847719077949487#media_player"
    assert normalize_x_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(url) == "https://x.com/beaski1chan/status/2120847719077949487"


@pytest.mark.parametrize(
    "alias_url",
    [
        "https://twitter.com/beaski1chan/status/2120847719077949487",
        "https://www.twitter.com/beaski1chan/status/2120847719077949487",
        "https://www.x.com/beaski1chan/status/2120847719077949487",
        "http://twitter.com/beaski1chan/status/2120847719077949487",
        "https://mobile.twitter.com/beaski1chan/status/2120847719077949487",
        "https://m.twitter.com/beaski1chan/status/2120847719077949487",
        "https://mobile.x.com/beaski1chan/status/2120847719077949487",
        "https://m.x.com/beaski1chan/status/2120847719077949487",
    ],
)
def test_existing_twitter_aliases_normalize_to_canonical_x(alias_url: str) -> None:
    assert detect_platform_from_url(alias_url) == "twitter"
    assert is_x_status_url(alias_url) is True
    assert normalize_x_url(alias_url) == "https://x.com/beaski1chan/status/2120847719077949487"
    assert normalize_media_url(alias_url) == "https://x.com/beaski1chan/status/2120847719077949487"


@pytest.mark.parametrize(
    "invalid_id_url",
    [
        "https://x.com/beaski1chan/status/not-a-status-id",
        "https://x.com/beaski1chan/status/",
        "https://x.com/beaski1chan/status/-12345",
        "https://x.com/beaski1chan/status/0",
        "https://x.com/beaski1chan/status/123abc456",
    ],
)
def test_invalid_status_id_rejected(invalid_id_url: str) -> None:
    assert normalize_x_url(invalid_id_url) is None
    assert is_x_status_url(invalid_id_url) is False

    service = MediaService()
    with pytest.raises(APIError) as exc:
        service.get_metadata(invalid_id_url)
    assert exc.value.code == "INVALID_X_URL"
    assert exc.value.status_code == 422


@pytest.mark.parametrize(
    "missing_user_url",
    [
        "https://x.com/status/2120847719077949487",
        "https://x.com//status/2120847719077949487",
    ],
)
def test_missing_username_rejected(missing_user_url: str) -> None:
    assert normalize_x_url(missing_user_url) is None
    assert is_x_status_url(missing_user_url) is False

    service = MediaService()
    with pytest.raises(APIError) as exc:
        service.get_metadata(missing_user_url)
    assert exc.value.code == "INVALID_X_URL"
    assert exc.value.status_code == 422


@pytest.mark.parametrize(
    "invalid_suffix_url",
    [
        "https://x.com/beaski1chan/status/2120847719077949487/video",
        "https://x.com/beaski1chan/status/2120847719077949487/video/",
        "https://x.com/beaski1chan/status/2120847719077949487/video/abc",
        "https://x.com/beaski1chan/status/2120847719077949487/video/0",
        "https://x.com/beaski1chan/status/2120847719077949487/photo/1",
        "https://x.com/beaski1chan/status/2120847719077949487/likes",
        "https://x.com/beaski1chan/status/2120847719077949487/retweets",
        "https://x.com/beaski1chan/status/2120847719077949487/quotes",
        "https://x.com/beaski1chan/status/2120847719077949487/video/1/extra",
    ],
)
def test_invalid_media_suffix_rejected(invalid_suffix_url: str) -> None:
    assert normalize_x_url(invalid_suffix_url) is None
    assert is_x_status_url(invalid_suffix_url) is False

    service = MediaService()
    with pytest.raises(APIError) as exc:
        service.get_metadata(invalid_suffix_url)
    assert exc.value.code == "INVALID_X_URL"
    assert exc.value.status_code == 422


@pytest.mark.parametrize(
    "unrelated_url",
    [
        "https://x.com/beaski1chan",
        "https://x.com/home",
        "https://x.com/explore",
        "https://twitter.com/search?q=nexora",
        "https://x.com/i/flow/login",
    ],
)
def test_unrelated_paths_rejected(unrelated_url: str) -> None:
    assert normalize_x_url(unrelated_url) is None
    assert is_x_status_url(unrelated_url) is False

    service = MediaService()
    with pytest.raises(APIError) as exc:
        service.get_metadata(unrelated_url)
    assert exc.value.code == "INVALID_X_URL"
    assert exc.value.status_code == 422


@pytest.mark.parametrize(
    "spoofed_url",
    [
        "https://fakex.com/beaski1chan/status/2120847719077949487",
        "https://x.com.attacker.com/beaski1chan/status/2120847719077949487",
        "https://evil-x.com/beaski1chan/status/2120847719077949487",
        "https://twitter.com.attacker.com/beaski1chan/status/2120847719077949487",
        "https://not-twitter.com/beaski1chan/status/2120847719077949487",
        "https://x.com@attacker.com/beaski1chan/status/2120847719077949487",
        "https://x.com:8443/beaski1chan/status/2120847719077949487",
    ],
)
def test_hostname_spoofing_attempts_rejected(spoofed_url: str) -> None:
    assert normalize_x_url(spoofed_url) is None
    assert is_x_status_url(spoofed_url) is False


# ============================================================================
# 2. Extraction Behavior & Authenticated Fallback Tests
# ============================================================================


def _sample_twitter_info() -> dict:
    return {
        "id": "2120847719077949487",
        "title": "Sample X Video Post",
        "description": "Video description",
        "uploader": "beaski1chan",
        "uploader_id": "beaski1chan",
        "duration": 45,
        "thumbnail": "https://pbs.twimg.com/media/preview.jpg",
        "webpage_url": "https://x.com/beaski1chan/status/2120847719077949487",
        "extractor": "Twitter",
        "extractor_key": "Twitter",
        "formats": [
            {
                "format_id": "http-270",
                "url": "https://video.twimg.com/ext_tw_video/2120847719077949487/pu/vid/480x270/270.mp4",
                "ext": "mp4",
                "width": 480,
                "height": 270,
                "vcodec": "avc1",
                "acodec": "none",
            },
            {
                "format_id": "http-720",
                "url": "https://video.twimg.com/ext_tw_video/2120847719077949487/pu/vid/1280x720/720.mp4",
                "ext": "mp4",
                "width": 1280,
                "height": 720,
                "vcodec": "avc1",
                "acodec": "none",
            },
            {
                "format_id": "http-1080",
                "url": "https://video.twimg.com/ext_tw_video/2120847719077949487/pu/vid/1920x1080/1080.mp4",
                "ext": "mp4",
                "width": 1920,
                "height": 1080,
                "vcodec": "avc1",
                "acodec": "none",
            },
            {
                "format_id": "audio-aac",
                "url": "https://video.twimg.com/ext_tw_video/2120847719077949487/pu/audio/aac.m4a",
                "ext": "m4a",
                "vcodec": "none",
                "acodec": "mp4a.40.2",
            },
        ],
    }


def test_canonical_url_reaches_ytdlp(monkeypatch: pytest.MonkeyPatch) -> None:
    service = MediaService()
    captured_urls: list[str] = []

    def mock_extract(url: str, **kwargs: object) -> dict:
        captured_urls.append(url)
        return _sample_twitter_info()

    monkeypatch.setattr(service, "_extract_info", mock_extract)

    # Submit URL A (with /video/1 and query parameters)
    raw_url = "https://x.com/beaski1chan/status/2120847719077949487/video/1?a=20VSUzUom472wzBR0UA&s=19"
    metadata = service.get_metadata(raw_url)

    # Verify that yt-dlp received the canonical URL, NOT the raw URL
    assert len(captured_urls) == 1
    assert captured_urls[0] == "https://x.com/beaski1chan/status/2120847719077949487"
    assert metadata.webpage_url == "https://x.com/beaski1chan/status/2120847719077949487"
    assert metadata.platform == "twitter"
    assert len(metadata.video_qualities) == 3


def test_initial_failure_triggers_authenticated_fallback(monkeypatch: pytest.MonkeyPatch) -> None:
    service = MediaService()
    calls: list[tuple[str, object]] = []

    def mock_extract_or_raise(url: str, *, cookie_file: object = None) -> dict:
        calls.append((url, cookie_file))
        if cookie_file is None:
            # Guest extraction fails with X_MEDIA_NOT_AVAILABLE
            raise APIError(
                code="X_MEDIA_NOT_AVAILABLE",
                message="Unable to access media",
                details="No video could be found in this tweet",
                status_code=422,
            )
        # Authenticated fallback extraction succeeds
        return _sample_twitter_info()

    monkeypatch.setattr(service, "_extract_info_or_raise_api_error", mock_extract_or_raise)

    # Mock authenticated provider availability
    mock_provider = MagicMock()
    mock_provider.source.value = "service_account"
    monkeypatch.setattr(service._x_auth_manager, "get_authenticated_provider", lambda **kw: mock_provider)
    monkeypatch.setattr(service._x_auth_manager, "acquire_session_lease", lambda **kw: "mock_cookies.txt")
    monkeypatch.setattr(service._x_auth_manager, "release_session_lease", lambda **kw: None)

    raw_url = "https://x.com/beaski1chan/status/2120847719077949487/video/1?a=20VSUzUom472wzBR0UA&s=19"
    metadata = service.get_metadata(raw_url)

    # Verify initial call was guest on canonical URL, followed by authenticated call on canonical URL
    assert len(calls) == 2
    assert calls[0] == ("https://x.com/beaski1chan/status/2120847719077949487", None)
    assert calls[1][0] == "https://x.com/beaski1chan/status/2120847719077949487"
    assert calls[1][1] == "mock_cookies.txt"
    assert metadata.platform == "twitter"
    assert metadata.webpage_url == "https://x.com/beaski1chan/status/2120847719077949487"


def test_equivalent_url_variants_share_snapshot_cache(monkeypatch: pytest.MonkeyPatch) -> None:
    service = MediaService()
    extraction_count = 0

    def mock_extract(url: str, **kwargs: object) -> dict:
        nonlocal extraction_count
        extraction_count += 1
        return _sample_twitter_info()

    monkeypatch.setattr(service, "_extract_info", mock_extract)

    url_a = "https://x.com/beaski1chan/status/2120847719077949487/video/1?a=20VSUzUom472wzBR0UA&s=19"
    url_b = "https://x.com/beaski1chan/status/2120847719077949487"
    url_c = "https://twitter.com/beaski1chan/status/2120847719077949487/video/2"

    meta_a = service.get_metadata(url_a)
    assert extraction_count == 1

    # Second and third calls must hit the cache with zero additional extractions
    meta_b = service.get_metadata(url_b)
    assert extraction_count == 1

    meta_c = service.get_metadata(url_c)
    assert extraction_count == 1

    assert meta_a.webpage_url == meta_b.webpage_url == meta_c.webpage_url == "https://x.com/beaski1chan/status/2120847719077949487"


def test_download_job_uses_canonical_url(monkeypatch: pytest.MonkeyPatch) -> None:
    service = MediaService()
    monkeypatch.setattr(service, "_extract_info", lambda _: _sample_twitter_info())

    url_a = "https://x.com/beaski1chan/status/2120847719077949487/video/1?a=20VSUzUom472wzBR0UA&s=19"
    request = MediaDownloadRequest(
        url=url_a,
        quality_height=720,
    )
    job = service.create_download_job(request)

    # Verify download job persists the canonical URL
    assert job.media_url == "https://x.com/beaski1chan/status/2120847719077949487"
    assert job.platform == "twitter"


def test_media_info_and_download_endpoints_with_url_variants(monkeypatch: pytest.MonkeyPatch) -> None:
    service = MediaService()
    monkeypatch.setattr(service, "_extract_info", lambda _: _sample_twitter_info())

    app = create_app()
    app.dependency_overrides[get_media_service] = lambda: service

    with TestClient(app) as client:
        url_a = "https://x.com/beaski1chan/status/2120847719077949487/video/1?a=20VSUzUom472wzBR0UA&s=19"
        url_b = "https://x.com/beaski1chan/status/2120847719077949487"

        # 1. POST /media/info with URL A -> HTTP 200
        resp_a = client.post("/media/info", json={"url": url_a})
        assert resp_a.status_code == 200
        data_a = resp_a.json()["data"]
        assert data_a["webpage_url"] == "https://x.com/beaski1chan/status/2120847719077949487"
        assert data_a["platform"] == "twitter"

        # 2. POST /media/info with URL B -> HTTP 200 with identical metadata
        resp_b = client.post("/media/info", json={"url": url_b})
        assert resp_b.status_code == 200
        data_b = resp_b.json()["data"]
        assert data_b["webpage_url"] == data_a["webpage_url"]

        # 3. POST /media/download with URL A -> HTTP 200
        resp_dl = client.post(
            "/media/download",
            json={"url": url_a, "quality_height": 1080},
        )
        assert resp_dl.status_code == 200
        job_id = resp_dl.json()["data"]["job_id"]
        assert job_id is not None

