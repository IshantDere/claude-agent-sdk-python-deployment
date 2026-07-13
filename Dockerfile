FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=3000

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends nodejs npm git ripgrep ca-certificates \
    && mkdir -p /workspace \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY src ./src

EXPOSE 3000/tcp

CMD ["sh", "-c", "uvicorn src.agent_service.main:app --host 0.0.0.0 --port ${PORT}"]
