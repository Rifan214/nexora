from __future__ import annotations

import logging
from typing import Any

from fastapi import FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.core.config import get_settings
from app.models.response import APIResponse

logger = logging.getLogger(__name__)


_IMPORT_SESSION_CODES = {
    "X_MEDIA_NOT_AVAILABLE": "twitter",
    "X_EXTRACTION_UNAVAILABLE": "twitter",
    "TIKTOK_LOGIN_REQUIRED": "tiktok",
    "TIKTOK_EXTRACTION_UNAVAILABLE": "tiktok",
    "INSTAGRAM_MEDIA_NOT_AVAILABLE": "instagram",
    "INSTAGRAM_EXTRACTION_UNAVAILABLE": "instagram",
}
_SESSION_RECONNECT_CODES = frozenset(
    {
        "SESSION_EXPIRED",
        "SESSION_INVALID",
        "SESSION_NOT_FOUND",
    }
)


_INVALID_URL_CODES = frozenset(
    {
        "INVALID_URL",
        "UNSUPPORTED_URL",
        "INVALID_X_URL",
        "INVALID_TIKTOK_URL",
        "INVALID_INSTAGRAM_URL",
        "UNSUPPORTED_PLATFORM",
        "VALIDATION_ERROR",
    }
)
_UNSUPPORTED_MEDIA_CODES = frozenset(
    {
        "UNSUPPORTED_MEDIA",
        "RULE34VIDEO_UNSUPPORTED_MEDIA",
        "NO_FORMATS",
        "MEDIA_NO_FORMATS",
    }
)


def _infer_error_category(
    code: str,
    status_code: int,
    message: str,
    details: str,
    *,
    authenticated: bool | None = None,
) -> str:
    upper_code = code.upper()
    haystack = f"{message} {details}".casefold()

    if upper_code in _SESSION_RECONNECT_CODES:
        return "session_expired"
    if status_code == 429 or "RATE_LIMIT" in upper_code or "TOO_MANY_REQUESTS" in upper_code or "429" in haystack:
        return "rate_limited"
    if authenticated is not True and (
        upper_code in _IMPORT_SESSION_CODES
        or status_code in {401, 403}
        or "AUTH_REQUIRED" in upper_code
        or "LOGIN_REQUIRED" in upper_code
    ):
        return "auth_required"
    if upper_code in _INVALID_URL_CODES or upper_code.startswith("INVALID_"):
        return "invalid_url"
    if upper_code in _UNSUPPORTED_MEDIA_CODES or upper_code.endswith("_UNSUPPORTED_MEDIA"):
        return "unsupported_media"
    if (
        status_code == 404
        or upper_code.endswith("_MEDIA_NOT_AVAILABLE")
        or upper_code in {"MEDIA_UNAVAILABLE", "RULE34VIDEO_MEDIA_NOT_AVAILABLE"}
        or (authenticated is True and upper_code == "TIKTOK_LOGIN_REQUIRED")
    ):
        return "media_unavailable"
    return "platform_unavailable"


def _infer_error_hints(
    code: str,
    message: str,
    details: str,
    *,
    authenticated: bool | None = None,
) -> tuple[str | None, str | None]:
    if code in _IMPORT_SESSION_CODES:
        hint = None if authenticated is True else "import_session"
        return _IMPORT_SESSION_CODES[code], hint

    if code in _SESSION_RECONNECT_CODES:
        haystack = f"{message} {details}".casefold()
        if "tiktok" in haystack:
            return "tiktok", "reconnect_session"
        if "instagram" in haystack:
            return "instagram", "reconnect_session"
        if "twitter" in haystack or haystack.startswith("x ") or " x " in haystack:
            return "twitter", "reconnect_session"
        return None, "reconnect_session"

    return None, None


class APIError(Exception):
    def __init__(
        self,
        *,
        code: str,
        message: str,
        details: str,
        status_code: int = 400,
        platform: str | None = None,
        action_hint: str | None = None,
        category: str | None = None,
        authenticated: bool | None = None,
    ) -> None:
        self.code = code
        self.message = message
        self.details = details
        self.status_code = status_code
        inferred_platform, inferred_action_hint = _infer_error_hints(
            code,
            message,
            details,
            authenticated=authenticated,
        )
        self.platform = platform if platform is not None else inferred_platform
        self.action_hint = action_hint if action_hint is not None else inferred_action_hint
        self.authenticated = authenticated
        self.category = (
            category
            if category is not None
            else _infer_error_category(
                code,
                status_code,
                message,
                details,
                authenticated=authenticated,
            )
        )
        super().__init__(details)


def _error_response(
    *,
    message: str,
    code: str,
    details: str,
    status_code: int,
    platform: str | None = None,
    action_hint: str | None = None,
    category: str | None = None,
    authenticated: bool | None = None,
) -> JSONResponse:
    payload = APIResponse[Any].fail(
        message=message,
        code=code,
        details=details,
        platform=platform,
        action_hint=action_hint,
        category=category,
        authenticated=authenticated,
    )
    return JSONResponse(status_code=status_code, content=payload.model_dump(exclude_none=True))


_SENSITIVE_LOC_PARTS = {
    "auth_token",
    "ct0",
    "sessionid",
    "sid_tt",
    "ds_user_id",
    "csrftoken",
    "password",
    "secret",
    "cookie",
    "cookies",
    "token",
    "credentials",
}


def _sanitize_validation_errors(errors: list[dict[str, Any]]) -> list[dict[str, Any]]:
    sanitized: list[dict[str, Any]] = []
    for err in errors:
        err_copy = dict(err)
        loc = err_copy.get("loc", ())
        if any(str(part).lower() in _SENSITIVE_LOC_PARTS for part in loc):
            err_copy.pop("input", None)
            if "ctx" in err_copy and isinstance(err_copy["ctx"], dict):
                ctx_copy = dict(err_copy["ctx"])
                ctx_copy.pop("actual_length", None)
                err_copy["ctx"] = ctx_copy
        sanitized.append(err_copy)
    return sanitized


def register_exception_handlers(app: FastAPI) -> None:
    @app.exception_handler(APIError)
    async def api_error_handler(_: Request, exc: APIError) -> JSONResponse:
        logger.warning("API error %s: %s", exc.code, exc.details)
        return _error_response(
            message=exc.message,
            code=exc.code,
            details=exc.details,
            status_code=exc.status_code,
            platform=exc.platform,
            action_hint=exc.action_hint,
            category=exc.category,
            authenticated=exc.authenticated,
        )

    @app.exception_handler(HTTPException)
    async def http_exception_handler(_: Request, exc: HTTPException) -> JSONResponse:
        detail = exc.detail if isinstance(exc.detail, str) else "Request could not be completed"
        logger.warning("HTTP error %s: %s", exc.status_code, detail)
        return _error_response(
            message=detail,
            code="HTTP_ERROR",
            details=detail,
            status_code=exc.status_code,
        )

    @app.exception_handler(RequestValidationError)
    async def validation_exception_handler(_: Request, exc: RequestValidationError) -> JSONResponse:
        logger.warning("Validation error: %s", _sanitize_validation_errors(exc.errors()))
        payload = APIResponse[Any].fail(
            message="Validation failed",
            code="VALIDATION_ERROR",
            details="One or more request fields are invalid",
        )
        return JSONResponse(status_code=422, content=payload.model_dump(exclude_none=True))

    @app.exception_handler(Exception)
    async def unhandled_exception_handler(_: Request, exc: Exception) -> JSONResponse:
        settings = get_settings()
        if settings.debug:
            logger.exception("Unhandled server error")
        else:
            logger.error("Unhandled server error: %s", exc)
        return _error_response(
            message="Something went wrong",
            code="INTERNAL_SERVER_ERROR",
            details="An unexpected error occurred",
            status_code=500,
        )