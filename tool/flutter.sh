#!/usr/bin/env bash
# Roda Flutter/Android dentro de container, com teto de CPU e memória.
# Uso: tool/flutter.sh <comando flutter>   ex: tool/flutter.sh test
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
IMAGE="instrumentisto/flutter@sha256:78f75ce0ad38c95ec51e12622fee3c31a8ca016a8c3adf0e149d1cdb37783d32"
exec nice -n 10 docker run --rm \
  --memory=2.5g --cpus=2 \
  --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -e GRADLE_USER_HOME=/tmp/.gradle -e PUB_CACHE=/tmp/.pub-cache \
  -e ANDROID_SDK_ROOT=/opt/android-sdk-linux -e ANDROID_HOME=/opt/android-sdk-linux \
  -v "$PROJ":/app -w /app \
  -v clinica_gradle:/tmp/.gradle -v clinica_pub:/tmp/.pub-cache \
  -v clinica_android_sdk:/opt/android-sdk-linux \
  "$IMAGE" flutter "$@"
