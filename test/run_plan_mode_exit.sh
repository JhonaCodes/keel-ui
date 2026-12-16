#!/usr/bin/env bash
# Runs the plan-mode exit test against the fake claude in
# test/agents/fixtures/plan_cli, never against the user's CLI.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/test/agents/fixtures/plan_cli:$PATH"
export SHELL=''
export KEEL_FAKE_PLAN=1
export TZ=UTC
KEEL_PLAN_FIXTURE_DIR="$(mktemp -d -t keel-plan-mode)"
export KEEL_PLAN_FIXTURE_DIR
trap 'rm -rf "$KEEL_PLAN_FIXTURE_DIR"' EXIT
flutter test --no-pub test/agents/plan_mode_exit_process_test.dart "$@"
