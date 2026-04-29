#!/usr/bin/env bash
SNAPSHOT=".team-state/session-snapshot.md"
if [ -f "$SNAPSHOT" ]; then
  cat "$SNAPSHOT"
fi
