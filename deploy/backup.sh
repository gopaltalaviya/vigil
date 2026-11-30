#!/bin/sh
# Copies the Vigil database out of its Docker volume. Safe while services run:
# VACUUM INTO writes a consistent snapshot from one read transaction, so it
# finishes even while the services keep writing (an online backup restarts on
# every write and may never finish). The volume is mounted read-write only
# because SQLite in WAL mode needs its shared-memory file; the database itself
# is not modified. Usage: deploy/backup.sh [target-dir]
set -eu
target="${1:-./backups}"
mkdir -p "$target"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
docker run --rm --user node -v vigil_vigil-data:/data -v "$(cd "$target" && pwd)":/backup \
  node:24-bookworm-slim node -e "
    const { DatabaseSync } = require('node:sqlite');
    const db = new DatabaseSync('/data/vigil.sqlite');
    db.exec(\"VACUUM INTO '/backup/vigil-${stamp}.sqlite'\");
    db.close();
    const copy = new DatabaseSync('/backup/vigil-${stamp}.sqlite', { readOnly: true });
    const check = copy.prepare('PRAGMA integrity_check').get().integrity_check;
    copy.close();
    if (check !== 'ok') { console.error('integrity check failed: ' + check); process.exit(1); }
    console.log('backup written, integrity ok');
  "
echo "$target/vigil-${stamp}.sqlite"
