FROM python:3.11-slim

WORKDIR /app
COPY pyproject.toml .
COPY app app
COPY alembic.ini .
COPY alembic alembic
RUN pip install --no-cache-dir . \
    && groupadd --system greencare \
    && useradd --system --gid greencare --no-create-home greencare

USER greencare
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
