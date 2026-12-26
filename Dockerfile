FROM ghcr.io/prefix-dev/pixi:0.87.0

WORKDIR /app
COPY pyproject.toml pixi.lock ./
COPY src/ ./src/
RUN pixi install --locked

RUN useradd -m gradio && chown gradio /app
USER gradio
ENV GRADIO_ANALYTICS_ENABLED=False \
    GRADIO_SERVER_NAME=0.0.0.0 \
    GRADIO_SERVER_PORT=8501
EXPOSE 8501
HEALTHCHECK --interval=10s --timeout=5s --start-period=15s \
    CMD .pixi/envs/default/bin/python -c "import requests; requests.get('http://127.0.0.1:8501/', timeout=3).raise_for_status()"
CMD [".pixi/envs/default/bin/python", "src/app.py"]
