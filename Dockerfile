FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    SIMULATION_MODE=true

WORKDIR /app

# Instalar dependencias Python sin caché de pip
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Crear usuario no-root dedicado para ejecutar el servicio ASGI
RUN groupadd --system appuser && \
    useradd --system --gid appuser --create-home appuser

# Copiar únicamente el código fuente y los recursos estáticos/plantillas
COPY --chown=appuser:appuser main.py telemetry_engine.py topology_config.py ./
COPY --chown=appuser:appuser templates ./templates
COPY --chown=appuser:appuser static ./static

USER appuser

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
