import inspect
import logging
import os
from typing import Any

from claude_agent_sdk import ClaudeAgentOptions, query

from .settings import Settings

logger = logging.getLogger(__name__)

DEFAULT_SYSTEM_PROMPT = """You are an execution agent with access to the tools provided in this request.
When the user asks you to read, create, modify, search for, or verify a file, you must use the appropriate filesystem tool.
When the user asks you to run or verify a command, you must use the Bash tool.
Do not merely describe an action, fabricate a tool result, or claim that work succeeded without a successful tool result.
After changing a file, verify the result with Read or another appropriate tool before reporting completion.
"""


def message_to_dict(message: Any) -> dict[str, Any]:
    data: dict[str, Any] = {"type": type(message).__name__}

    for attr in ("result", "session_id", "total_cost_usd", "duration_ms", "num_turns"):
        if hasattr(message, attr):
            data[attr] = getattr(message, attr)

    if hasattr(message, "content"):
        content = getattr(message, "content")
        data["content"] = _serialize(content)

    data["tool_events"] = extract_tool_events(data)
    return data


def extract_tool_events(payload: Any) -> list[dict[str, Any]]:
    events: list[dict[str, Any]] = []
    _collect_tool_events(payload, events)
    return events


def extract_result(message: Any) -> str | None:
    if hasattr(message, "result"):
        result = getattr(message, "result")
        return str(result) if result is not None else None
    return None


def extract_session_id(message: Any) -> str | None:
    if hasattr(message, "session_id"):
        session_id = getattr(message, "session_id")
        return str(session_id) if session_id else None
    return None


async def run_agent(
    *,
    prompt: str,
    settings: Settings,
    cwd: str | None = None,
    model: str | None = None,
    max_turns: int | None = None,
    permission_mode: str | None = None,
    tools: list[str] | None = None,
    allowed_tools: list[str] | None = None,
    session_id: str | None = None,
):
    _configure_litellm_auth(settings)

    option_values = {
        "cwd": cwd or settings.agent_workdir,
        "model": model or settings.litellm_model,
        "max_turns": max_turns or settings.agent_max_turns,
        "permission_mode": permission_mode or settings.agent_permission_mode,
        "tools": tools or settings.default_tools,
        "allowed_tools": allowed_tools or settings.default_allowed_tools,
        "system_prompt": DEFAULT_SYSTEM_PROMPT,
    }
    options = ClaudeAgentOptions(**_accepted_kwargs(ClaudeAgentOptions, option_values))

    kwargs: dict[str, Any] = {"prompt": prompt, "options": options}
    if session_id and "session_id" in inspect.signature(query).parameters:
        kwargs["session_id"] = session_id

    async for message in query(**kwargs):
        yield message


def _serialize(value: Any) -> Any:
    if isinstance(value, (str, int, float, bool)) or value is None:
        return value
    if isinstance(value, list):
        return [_serialize(item) for item in value]
    if isinstance(value, tuple):
        return [_serialize(item) for item in value]
    if isinstance(value, dict):
        return {str(key): _serialize(item) for key, item in value.items()}
    if hasattr(value, "model_dump"):
        return _serialize(value.model_dump())
    if hasattr(value, "__dict__"):
        return _serialize(value.__dict__)
    return str(value)


def _collect_tool_events(value: Any, events: list[dict[str, Any]]) -> None:
    if isinstance(value, list):
        for item in value:
            _collect_tool_events(item, events)
        return

    if not isinstance(value, dict):
        return

    block_type = value.get("type")
    is_tool_use = block_type in {"tool_use", "server_tool_use"} or (
        "name" in value and "input" in value and "id" in value
    )
    is_tool_result = block_type in {"tool_result", "server_tool_result"} or (
        "tool_use_id" in value and "content" in value
    )

    if is_tool_use:
        event = {
            "event": "tool_use",
            "id": value.get("id"),
            "name": value.get("name"),
            "input": value.get("input"),
        }
        events.append(event)
        logger.info("Agent tool_use name=%s id=%s input=%s", event["name"], event["id"], event["input"])
    elif is_tool_result:
        event = {
            "event": "tool_result",
            "tool_use_id": value.get("tool_use_id"),
            "content": value.get("content"),
            "is_error": value.get("is_error"),
        }
        events.append(event)
        logger.info("Agent tool_result id=%s is_error=%s", event["tool_use_id"], event["is_error"])

    for item in value.values():
        _collect_tool_events(item, events)


def _accepted_kwargs(callable_obj: Any, values: dict[str, Any]) -> dict[str, Any]:
    signature = inspect.signature(callable_obj)
    if any(param.kind == inspect.Parameter.VAR_KEYWORD for param in signature.parameters.values()):
        return values
    return {key: value for key, value in values.items() if key in signature.parameters}


def _configure_litellm_auth(settings: Settings) -> None:
    os.environ["ANTHROPIC_BASE_URL"] = settings.anthropic_base_url
    os.environ["ANTHROPIC_API_KEY"] = settings.litellm_virtual_key
    os.environ["ANTHROPIC_AUTH_TOKEN"] = settings.litellm_virtual_key
