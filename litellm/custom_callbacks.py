import logging

logger = logging.getLogger("litellm-agent")


async def agent_success_callback(kwargs, completion_response, start_time, end_time):
    model = kwargs.get("model")
    duration = (end_time - start_time).total_seconds()
    logger.info("LiteLLM success model=%s duration=%.3fs", model, duration)


async def agent_failure_callback(kwargs, completion_response, start_time, end_time):
    model = kwargs.get("model")
    duration = (end_time - start_time).total_seconds()
    logger.warning("LiteLLM failure model=%s duration=%.3fs", model, duration)
