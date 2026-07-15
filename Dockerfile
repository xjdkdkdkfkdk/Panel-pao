# syntax=docker/dockerfile:1
# PasarGuard - Railway deploy
ARG PYTHON_VERSION=3.12

# ── Stage 1: build ──────────────────────────────────────────────────────────
FROM ghcr.io/astral-sh/uv:python${PYTHON_VERSION}-bookworm-slim AS builder

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=0 \
    DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        gcc python3-dev libc6-dev git curl nodejs npm \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

RUN git clone --depth 1 --branch main https://github.com/PasarGuard/panel.git .

RUN uv sync --frozen --no-dev

RUN if [ -d "dashboard" ]; then \
        cd dashboard \
        && npm install --no-audit --no-fund \
        && npm run build \
        && cd ..; \
    fi

# ── Stage 2: runtime ────────────────────────────────────────────────────────
FROM python:${PYTHON_VERSION}-slim-bookworm

ENV PATH="/code/.venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    TZ=UTC \
    PORT=8000

WORKDIR /code

RUN apt-get update && apt-get install -y --no-install-recommends \
        curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /build /code

COPY start-railway.sh /code/start-railway.sh
RUN chmod +x /code/start-railway.sh

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=5 \
    CMD curl -fsS "http://127.0.0.1:${PORT:-8000}/" || exit 1

ENTRYPOINT ["bash", "/code/start-railway.sh"]
