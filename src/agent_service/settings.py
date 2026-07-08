from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    agent_port: int = Field(default=3000, alias="AGENT_PORT")
    agent_permission_mode: str = Field(default="acceptEdits", alias="AGENT_PERMISSION_MODE")
    agent_max_turns: int = Field(default=10, alias="AGENT_MAX_TURNS")
    agent_tools: str | None = Field(default=None, alias="AGENT_TOOLS")
    agent_allowed_tools: str = Field(
        default="Read,Write,Edit,Bash,Glob,Grep,WebSearch,WebFetch",
        alias="AGENT_ALLOWED_TOOLS",
    )
    agent_workdir: str = Field(default="/workspace", alias="AGENT_WORKDIR")

    anthropic_base_url: str = Field(default="http://litellm:4000", alias="ANTHROPIC_BASE_URL")
    litellm_virtual_key: str = Field(default="sk-litellm-virtual-key", alias="LITELLM_VIRTUAL_KEY")
    litellm_model: str = Field(default="anthropic/claude-sonnet-4-20250514", alias="LITELLM_MODEL")

    database_url: str = Field(
        default="postgresql://agent:agent_password@postgres:5432/agentdb",
        alias="DATABASE_URL",
    )

    @property
    def async_database_url(self) -> str:
        if self.database_url.startswith("postgresql+asyncpg://"):
            return self.database_url
        if self.database_url.startswith("postgresql://"):
            return self.database_url.replace("postgresql://", "postgresql+asyncpg://", 1)
        return self.database_url

    @property
    def default_tools(self) -> list[str]:
        return _csv(self.agent_tools or self.agent_allowed_tools)

    @property
    def default_allowed_tools(self) -> list[str]:
        return _csv(self.agent_allowed_tools)


def _csv(value: str) -> list[str]:
    return [item.strip() for item in value.split(",") if item.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
