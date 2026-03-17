#!/bin/bash
# Entrypoint script that properly expands environment variables for STRATfinder

exec /app/run_STRATfinder.sh "$MCRROOT/" "$@"
