
#!/usr/bin/env bash
set -Eeuo pipefail

IMAGE="${1:?Image par digest obligatoire}"
EXPECTED_VERSION="${2:?Version attendue obligatoire}"
CONTAINER="todo-app-preprod"
BASE_URL="http://localhost:5000"
PREVIOUS_IMAGE=""
PREVIOUS_VERSION=""

check_service() {
    local expected="$1"
    local version

    for i in {1..15}; do
        if curl -fsS --max-time 3 "$BASE_URL/health"; then
            if version=$(curl -fsS --max-time 3 "$BASE_URL/version" |
                python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])'); then
                if [[ "$version" == "$expected" ]]; then
                    echo "Version validee : $version"
                    return 0
                fi
            fi
        fi
        sleep 2
    done

    return 1
}

start_container() {
    docker run -d \
        --name "$CONTAINER" \
        --restart unless-stopped \
        -p 5000:5000 \
        "$1"
}

rollback() {
    trap - ERR
    echo "ECHEC DU DEPLOIEMENT"
    docker logs "$CONTAINER" 2>&1 || true
    docker rm -f "$CONTAINER" || true

    if [[ -n "$PREVIOUS_IMAGE" ]]; then
        echo "Rollback vers : $PREVIOUS_IMAGE"

        if start_container "$PREVIOUS_IMAGE" &&
            check_service "$PREVIOUS_VERSION"; then
            echo "ROLLBACK REUSSI"
        else
            echo "ECHEC DU ROLLBACK"
        fi
    else
        echo "Aucune image precedente disponible"
    fi

    exit 1
}

if [[ ! "$IMAGE" =~ @sha256:[a-f0-9]{64}$ ]]; then
    echo "Une reference par digest est obligatoire"
    exit 1
fi

if docker container inspect "$CONTAINER" >/dev/null 2>&1; then
    PREVIOUS_IMAGE=$(docker image inspect \
        "$(docker inspect "$CONTAINER" --format '{{.Image}}')" \
        --format '{{index .RepoDigests 0}}')

    PREVIOUS_VERSION=$(curl -fsS --max-time 3 "$BASE_URL/version" |
        python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])')

    printf '%s\n' "$PREVIOUS_IMAGE" > "$HOME/rollback-previous.txt"

    echo "Image precedente : $PREVIOUS_IMAGE"
    echo "Version precedente : $PREVIOUS_VERSION"
fi

docker pull "$IMAGE"

trap rollback ERR

if docker container inspect "$CONTAINER" >/dev/null 2>&1; then
    docker rm -f "$CONTAINER"
fi

start_container "$IMAGE"
check_service "$EXPECTED_VERSION"

trap - ERR

docker ps
echo "DEPLOIEMENT REUSSI : $EXPECTED_VERSION"
