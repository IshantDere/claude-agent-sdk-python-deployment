from contextlib import asynccontextmanager
from uuid import UUID

from fastapi import Depends, FastAPI, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from .claude_agent import extract_result, extract_session_id, extract_tool_events, message_to_dict, run_agent
from .db import get_session, init_db
from .models import AgentMessage, AgentRun
from .schemas import HealthResponse, RunRequest, RunResponse
from .settings import get_settings

settings = get_settings()


@asynccontextmanager
async def lifespan(_: FastAPI):
    await init_db()
    yield


app = FastAPI(title="Claude Agent SDK Service", version="0.1.0", lifespan=lifespan)


@app.get("/health", response_model=HealthResponse)
async def health() -> HealthResponse:
    return HealthResponse(
        status="ok",
        litellm_base_url=settings.anthropic_base_url,
        model=settings.litellm_model,
    )


@app.post("/runs", response_model=RunResponse)
async def create_run(
    request: RunRequest,
    session: AsyncSession = Depends(get_session),
) -> RunResponse:
    run = AgentRun(
        prompt=request.prompt,
        status="running",
        model=request.model or settings.litellm_model,
        session_id=request.session_id,
    )
    session.add(run)
    await session.commit()
    await session.refresh(run)

    messages: list[dict] = []
    tool_events: list[dict] = []
    result: str | None = None
    sdk_session_id = request.session_id

    try:
        sequence = 0
        async for message in run_agent(
            prompt=request.prompt,
            settings=settings,
            cwd=request.cwd,
            model=request.model,
            max_turns=request.max_turns,
            permission_mode=request.permission_mode,
            tools=request.tools,
            allowed_tools=request.allowed_tools,
            session_id=request.session_id,
        ):
            payload = message_to_dict(message)
            messages.append(payload)
            tool_events.extend(payload.get("tool_events", []))

            maybe_result = extract_result(message)
            if maybe_result:
                result = maybe_result

            maybe_session_id = extract_session_id(message)
            if maybe_session_id:
                sdk_session_id = maybe_session_id

            session.add(
                AgentMessage(
                    run_id=run.id,
                    sequence=sequence,
                    kind=payload["type"],
                    payload=payload,
                )
            )
            sequence += 1

        run.status = "completed"
        run.result = result
        run.session_id = sdk_session_id
        await session.commit()
    except Exception as exc:
        run.status = "failed"
        run.error = str(exc)
        await session.commit()
        raise HTTPException(status_code=500, detail=str(exc)) from exc

    return RunResponse(
        run_id=run.id,
        status=run.status,
        result=run.result,
        session_id=run.session_id,
        messages=messages,
        tool_events=tool_events,
    )


@app.get("/runs/{run_id}", response_model=RunResponse)
async def get_run(run_id: UUID, session: AsyncSession = Depends(get_session)) -> RunResponse:
    stmt = select(AgentRun).options(selectinload(AgentRun.messages)).where(AgentRun.id == run_id)
    run = (await session.execute(stmt)).scalar_one_or_none()
    if run is None:
        raise HTTPException(status_code=404, detail="Run not found")

    return RunResponse(
        run_id=run.id,
        status=run.status,
        result=run.result,
        session_id=run.session_id,
        messages=[message.payload for message in run.messages],
        tool_events=[
            event
            for message in run.messages
            for event in extract_tool_events(message.payload)
        ],
    )
