#!/bin/bash
set -euo pipefail

# Script entrypoint for running Playwright tests against mounted JS source
# Expects host to mount code at /cs571/src and tests at /cs571/test

OG_ROOT=/cs571 # read-only mount from host
ROOT=/cs571_go # writable copy for container operations

echo "Preparing writable copy of source and tests..."
cp -R "$OG_ROOT/." "$ROOT/."
echo "Copy complete."

SRC="$ROOT/src"
TESTS="$ROOT/test"

if [ ! -d "$SRC" ]; then
  echo "ERROR: Source directory $SRC does not exist or is not mounted." >&2
  exit 2
fi
if [ ! -d "$TESTS" ]; then
  echo "ERROR: Test directory $TESTS does not exist or is not mounted." >&2
  exit 2
fi

cd "$ROOT"

echo "Using node: $(node --version)"

PREINSTALLS_DIR="$ROOT/.preinstalls"
export PATH="$PREINSTALLS_DIR/node_modules/.bin:$PATH"
export PLAYWRIGHT_BROWSERS_PATH="/home/cs571bot/.cache/ms-playwright"

echo "Running tests from $TESTS against source at $SRC"

# Determine mode (HTML or REACT). Default to HTML.
MODE=${1:-HTML}
echo "Run mode: $MODE"

HTTP_PORT=5173
CS571_BASE_URL="http://127.0.0.1:${HTTP_PORT}"
export CS571_BASE_URL

if [ "$MODE" = "HTML" ]; then
  echo "Starting static server to serve $SRC at $CS571_BASE_URL"
  if command -v http-server >/dev/null 2>&1; then
    http-server "$SRC" -p $HTTP_PORT --silent &
    SERVER_PID=$!
  else
    if [ -d "$PREINSTALLS_DIR" ]; then
      "$PREINSTALLS_DIR/node_modules/.bin/http-server" "$SRC" -p $HTTP_PORT --silent &
      SERVER_PID=$!
    else
      echo "Warning: http-server not available. Tests expecting a URL may fail." >&2
      SERVER_PID=
    fi
  fi
elif [ "$MODE" = "REACT" ]; then
  echo "Starting React dev server in $SRC (npm i && npm run dev)"
  cd "$SRC"
  if [ -f package.json ]; then
    npm i --no-audit --no-fund
    npm run dev &
    SERVER_PID=$!
    # Return to root for consistency
    cd "$ROOT"
  else
    echo "ERROR: No package.json in $SRC; cannot start React dev server" >&2
    exit 3
  fi
else
  echo "ERROR: Unknown mode '$MODE'. Supported modes: HTML, REACT" >&2
  exit 4
fi

# Wait for the server to accept connections (simple TCP check) with a timeout
if [ -n "${SERVER_PID:-}" ]; then
  MAX_WAIT=60
  i=0
  while ! (echo > /dev/tcp/127.0.0.1/$HTTP_PORT) >/dev/null 2>&1; do
    i=$((i+1))
    if [ $i -ge $MAX_WAIT ]; then
      echo "ERROR: Server did not become available on port $HTTP_PORT" >&2
      exit 5
    fi
    sleep 0.5
  done
fi

sleep 1 # Extra wait to ensure server is fully ready

cd "$TESTS"
npm install --no-audit --no-fund
npx playwright test

EXIT_CODE=$?
echo "Tests finished with exit code $EXIT_CODE"
exit $EXIT_CODE
