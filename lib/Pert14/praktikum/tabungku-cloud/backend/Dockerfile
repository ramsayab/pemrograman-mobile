FROM python:3.12

ARG INSTALL_DEV=true

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /code

COPY requirements.txt requirements-dev.txt ./
RUN if [ "$INSTALL_DEV" = "true" ]; then \
        pip install --no-cache-dir -r requirements-dev.txt; \
    else \
        pip install --no-cache-dir -r requirements.txt; \
    fi

COPY . .

# User biasa (bukan root) untuk produksi; dipilih lewat `user: app` di docker-compose.prod.yml.
RUN useradd --create-home --uid 1000 app \
    && mkdir -p /data/uploads \
    && chown -R app:app /data/uploads /code

EXPOSE 8000
CMD ["sh", "start.sh"]
