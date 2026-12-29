#!/bin/bash
# Runs the live test against each server given as "URL USER PASSWORD" or "URL".
cd "$(dirname "$0")/.." && blood build es_live.main -o es-live >/dev/null || exit 1
code=0; for s in "$@"; do ./es-live $s || code=1; done; exit $code
