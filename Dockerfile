FROM python:3.12-slim AS base

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

RUN python -m pip install --no-cache-dir --upgrade pip setuptools

FROM base AS builder

COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM base AS runtime

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

ARG APP_VERSION=0.0.0-dev
ENV APP_VERSION=${APP_VERSION}

RUN useradd --create-home --uid 10001 appuser

COPY --from=builder /install /usr/local
COPY src ./src
COPY wsgi.py ./

RUN chown -R appuser:appuser /app

USER appuser

EXPOSE 10000

CMD ["sh", "-c", "exec gunicorn --bind 0.0.0.0:${PORT:-10000} --workers ${GUNICORN_WORKERS:-1} --access-logfile - --error-logfile - --log-level ${LOG_LEVEL:-info} wsgi:app"]