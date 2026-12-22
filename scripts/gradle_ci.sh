#!/usr/bin/env bash
# Retry one dependency transport failure. A test, lint or compiler error is final.
set -euo pipefail
log=$(mktemp)
trap 'rm -f "$log"' EXIT
if "$@" 2>&1 | tee "$log"; then exit 0; else status=$?; fi
if grep -Eiq 'Could not (GET|HEAD|download)|Could not resolve all artifacts' "$log" &&
   grep -Eiq 'status code (429|502|503|504)|Read timed out|Connection timed out' "$log" &&
   ! grep -Eiq 'failing tests|tests failed|lint found|compilation error|^e: |^error:' "$log"; then
  echo 'Retrying a transient dependency download once.'
  sleep 15
  "$@"
else
  exit "$status"
fi
