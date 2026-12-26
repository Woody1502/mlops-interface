#!/bin/sh
set -eu

: "${IMAGE:?Specify the Docker Hub image and tag}"
name=mlops-interface
previous="$name-previous"
export MODEL_API_URL="${MODEL_API_URL:-https://clearmlpredict.duckdns.org/serve/sentiment_analyze/1}"

docker pull "$IMAGE"
if docker container inspect "$previous" >/dev/null 2>&1; then
    echo "Check the existing backup container $previous before deploying." >&2
    exit 1
fi

wait_ready() {
    for attempt in $(seq 1 40); do
        status=$(docker inspect -f '{{.State.Health.Status}}' "$name") || return 1
        if [ "$status" = healthy ] && curl -fsS --max-time 5 http://127.0.0.1:8501/config >/dev/null; then
            return 0
        fi
        if [ "$status" = unhealthy ]; then break; fi
        sleep 3
    done
    return 1
}

rollback() {
    if [ -n "${candidate:-}" ]; then docker rm -f "$candidate"; fi
    if docker container inspect "$previous" >/dev/null 2>&1; then
        docker rename "$previous" "$name"
        docker start "$name"
        wait_ready || echo "Previous container failed its readiness check." >&2
    fi
}

candidate=
if docker container inspect "$name" >/dev/null 2>&1; then
    docker rename "$name" "$previous"
    trap rollback EXIT
    docker stop "$previous"
else
    trap rollback EXIT
fi

candidate=$(docker create --name "$name" --restart unless-stopped \
    --network bridge -p 127.0.0.1:8501:8501 \
    --security-opt no-new-privileges:true --cap-drop ALL \
    -e MODEL_API_URL "$IMAGE")
docker start "$candidate"

if ! wait_ready; then
    echo "Gradio failed its readiness check." >&2
    exit 1
fi
trap - EXIT
if docker container inspect "$previous" >/dev/null 2>&1; then
    docker rm "$previous"
fi
