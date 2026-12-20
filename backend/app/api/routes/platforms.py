from __future__ import annotations

from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel, Field

from app.models.response import APIResponse

router = APIRouter(prefix="/platforms", tags=["platforms"])


class PlatformAuthField(BaseModel):
    """Schema describing a single credential field required to import a cookie session."""

    name: str = Field(..., min_length=1)
    label: str = Field(..., min_length=1)
    required: bool = Field(default=True)
    hint: str | None = Field(default=None)


class PlatformCapability(BaseModel):
    """Metadata describing a supported Nexora media platform and its capabilities."""

    id: str = Field(..., min_length=1)
    display_name: str = Field(..., min_length=1)
    supports_playlist: bool = Field(default=False)
    auth_mode: Literal["none", "user_session", "server_env"] = Field(default="none")
    auth_header: str | None = Field(default=None)
    auth_fields: list[PlatformAuthField] = Field(default_factory=list)


_PLATFORM_CATALOG: tuple[PlatformCapability, ...] = (
    PlatformCapability(
        id="youtube",
        display_name="YouTube",
        supports_playlist=True,
        auth_mode="none",
    ),
    PlatformCapability(
        id="tiktok",
        display_name="TikTok",
        supports_playlist=False,
        auth_mode="user_session",
        auth_header="TikTok-Session-ID",
        auth_fields=[
            PlatformAuthField(
                name="sessionid",
                label="sessionid (Required)",
                required=True,
                hint="Enter sessionid cookie",
            ),
            PlatformAuthField(
                name="sid_tt",
                label="sid_tt (Optional)",
                required=False,
                hint="Enter sid_tt cookie",
            ),
        ],
    ),
    PlatformCapability(
        id="twitter",
        display_name="X / Twitter",
        supports_playlist=True,
        auth_mode="user_session",
        auth_header="X-Session-ID",
        auth_fields=[
            PlatformAuthField(
                name="auth_token",
                label="auth_token (Required)",
                required=True,
                hint="Enter auth_token cookie",
            ),
            PlatformAuthField(
                name="ct0",
                label="ct0 (CSRF Token)",
                required=True,
                hint="Enter ct0 cookie",
            ),
        ],
    ),
    PlatformCapability(
        id="instagram",
        display_name="Instagram",
        supports_playlist=True,
        auth_mode="user_session",
        auth_header="Instagram-Session-ID",
        auth_fields=[
            PlatformAuthField(
                name="sessionid",
                label="sessionid (Required)",
                required=True,
                hint="Enter sessionid cookie",
            ),
            PlatformAuthField(
                name="ds_user_id",
                label="ds_user_id (Optional)",
                required=False,
                hint="Enter ds_user_id cookie",
            ),
        ],
    ),
    PlatformCapability(
        id="facebook",
        display_name="Facebook",
        supports_playlist=True,
        auth_mode="server_env",
    ),
    PlatformCapability(
        id="reddit",
        display_name="Reddit",
        supports_playlist=True,
        auth_mode="server_env",
    ),
    PlatformCapability(
        id="hanime",
        display_name="Hanime",
        supports_playlist=False,
        auth_mode="none",
    ),
    PlatformCapability(
        id="danbooru",
        display_name="Danbooru",
        supports_playlist=False,
        auth_mode="none",
    ),
    PlatformCapability(
        id="rule34video",
        display_name="Rule34Video",
        supports_playlist=False,
        auth_mode="none",
    ),
)


@router.get(
    "",
    response_model=APIResponse[list[PlatformCapability]],
    summary="List supported media platforms and capabilities",
    response_model_exclude_none=True,
)
def list_platforms() -> APIResponse[list[PlatformCapability]]:
    return APIResponse.ok(data=list(_PLATFORM_CATALOG))
