#!/usr/bin/env bash
# Prints each table's row count in the stack's four databases, one line per
# table, <database> <table> <rows>, or <database> - absent for a database that
# doesn't exist or is empty, as SEAD's update procedure counts them. Opens each
# database read-only. Takes the Compose project's name.
set -euo pipefail
project="$1"
for entry in sead_core_data/sead.db edge_data/edge.db pin_data/pin-service.db sourcedata_data/sourcedata.db; do
  volume="${project}_${entry%%/*}"
  file="${entry##*/}"
  mountpoint="$(docker volume inspect --format '{{ .Mountpoint }}' "$volume" 2>/dev/null || true)"
  db="${mountpoint}/${file}"
  if [ -z "$mountpoint" ] || [ ! -s "$db" ]; then
    echo "$file - absent"
    continue
  fi
  # Assigned first, since set -e ignores a failure inside an argument. The
  # timeout waits out a service's write lock instead of failing at once.
  tables="$(sqlite3 -cmd '.timeout 5000' -readonly "$db" "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;")"
  for table in $tables; do
    rows="$(sqlite3 -cmd '.timeout 5000' -readonly "$db" "SELECT count(*) FROM \"$table\";")"
    echo "$file $table $rows"
  done
done
