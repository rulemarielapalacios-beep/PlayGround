#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
: "${RUNTIME_DIR:?RUNTIME_DIR must point to the OMGithub runtime}"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR outside the project for capture evidence}"

CAPTURE_DIR="$(/usr/bin/time -p realpath -m "$CAPTURE_DIR")"
case "$CAPTURE_DIR/" in
  "$PROJECT_DIR/"*) echo "Capture evidence must be outside the project: $CAPTURE_DIR" >&2; exit 1 ;;
esac

/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
export CAPTURE_DIR
export CAPTURE_READY_SELECTOR="${CAPTURE_READY_SELECTOR:-canvas}"
export CAPTURE_START_SELECTOR="${CAPTURE_START_SELECTOR:-#start}"
export CAPTURE_STRICT="${CAPTURE_STRICT:-1}"
cd "$PROJECT_DIR"
/usr/bin/time -p node "${RUNTIME_DIR}/scripts/default-capture.mjs"
