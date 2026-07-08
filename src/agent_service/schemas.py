from typing import Any
from uuid import UUID

from pydantic import BaseModel, Field


class RunRequest(BaseModel):
    prompt: str = Field(min_length=1)
    session_id: str | None = None
    cwd: str | None = None
    model: str | None = None
    max_turns: int | None = Field(default=None, ge=1, le=100)
    permission_mode: str | None = None
    tools: list[str] | None = None
    allowed_tools: list[str] | None = None


class RunResponse(BaseModel):
    run_id: UUID
    status: str
    result: str | None
    session_id: str | None
    messages: list[dict[str, Any]]
    tool_events: list[dict[str, Any]] = Field(default_factory=list)


class HealthResponse(BaseModel):
    status: str
    litellm_base_url: str
    model: str
