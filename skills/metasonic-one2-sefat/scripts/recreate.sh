#!/usr/bin/env bash
# Recreates the local SQL Server container, then attaches data.
#
# Usage:
#   ./recreate.sh                      # new container on the existing volume (metasonicone2-data)
#   ./recreate.sh --volume NAME        # new container on another existing named volume
#   ./recreate.sh --data-path DIR      # copy the .mdf/.ldf files in DIR into a fresh volume and attach them
#
# --data-path never touches the existing volume: it uses metasonicone2-attached.
# Secrets are not written to disk; LOCAL_SA_PASSWORD is a local-only dev password.
set -euo pipefail

CONTAINER="metasonicone2-local"
IMAGE="mcr.microsoft.com/mssql/server:2022-latest"
LOCAL_PORT="${LOCAL_PORT:-14331}"
LOCAL_SA_PASSWORD="${LOCAL_SA_PASSWORD:-Metasonic!Local2026}"
DB_NAME="${DB_NAME:-metasonicOne2_Sefat}"
VOLUME="metasonicone2-data"
ATTACH_VOLUME="metasonicone2-attached"
IMPORT_MOUNT="/var/opt/mssql/import"
SQLCMD="/opt/mssql-tools18/bin/sqlcmd"
DATA_PATH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --volume) VOLUME="$2"; shift 2 ;;
    --data-path) DATA_PATH="$2"; shift 2 ;;
    --db-name) DB_NAME="$2"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

command -v docker >/dev/null 2>&1 || { echo "docker is not installed" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is not running" >&2; exit 1; }

sql() {
  docker exec -e SQLCMDPASSWORD="$LOCAL_SA_PASSWORD" "$CONTAINER" "$SQLCMD" -S localhost -U sa -C -b -W -h -1 "$@"
}

MOUNTS=(-v "$VOLUME:/var/opt/mssql")

if [[ -n "$DATA_PATH" ]]; then
  [[ -d "$DATA_PATH" ]] || { echo "not a folder: $DATA_PATH" >&2; exit 1; }
  ls "$DATA_PATH"/*.mdf >/dev/null 2>&1 || { echo "no .mdf files in $DATA_PATH" >&2; exit 1; }
  VOLUME="$ATTACH_VOLUME"
  MOUNTS=(-v "$VOLUME:/var/opt/mssql" -v "$VOLUME-import:$IMPORT_MOUNT")
  echo "==> Copying data files from $DATA_PATH into volume $VOLUME-import"
  docker volume create "$VOLUME-import" >/dev/null
  docker run --rm --entrypoint /bin/bash -u 0 \
    -v "$VOLUME-import:/import" -v "$DATA_PATH:/src:ro" "$IMAGE" \
    -c "rm -rf /import/* && cp -a /src/. /import/ && chown -R 10001:0 /import && chmod -R u+rw /import"
fi

echo "==> Recreating container $CONTAINER on volume $VOLUME"
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$CONTAINER" --restart unless-stopped \
  -e ACCEPT_EULA=Y -e MSSQL_SA_PASSWORD="$LOCAL_SA_PASSWORD" -e MSSQL_PID=Developer \
  -p "$LOCAL_PORT:1433" "${MOUNTS[@]}" "$IMAGE" >/dev/null

echo "==> Waiting for SQL Server to accept logins"
ready=0
for _ in $(seq 1 60); do
  if sql -Q "SELECT 1" >/dev/null 2>&1; then ready=1; break; fi
  sleep 2
done
[[ $ready -eq 1 ]] || { echo "SQL Server did not become ready; see: docker logs $CONTAINER" >&2; exit 1; }

if [[ -n "$DATA_PATH" ]]; then
  echo "==> Attaching $DB_NAME from $IMPORT_MOUNT"
  data_clause=""
  while IFS= read -r f; do
    [[ -n "$f" ]] && data_clause+="${data_clause:+, }(FILENAME = N'$f')"
  done < <(docker exec "$CONTAINER" sh -c "ls $IMPORT_MOUNT/*.mdf $IMPORT_MOUNT/*.ndf 2>/dev/null")
  log_clause=""
  while IFS= read -r f; do
    [[ -n "$f" ]] && log_clause+="${log_clause:+, }(FILENAME = N'$f')"
  done < <(docker exec "$CONTAINER" sh -c "ls $IMPORT_MOUNT/*.ldf 2>/dev/null")
  if [[ -n "$log_clause" ]]; then
    attach="CREATE DATABASE [$DB_NAME] ON $data_clause LOG ON $log_clause FOR ATTACH;"
  else
    attach="CREATE DATABASE [$DB_NAME] ON $data_clause FOR ATTACH_REBUILD_LOG;"
  fi
  sql -Q "IF DB_ID(N'$DB_NAME') IS NOT NULL BEGIN ALTER DATABASE [$DB_NAME] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$DB_NAME]; END; $attach"
fi

echo "==> Verifying"
present=$(sql -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = N'$DB_NAME'" | tr -d '[:space:]')
if [[ "$present" == "1" ]]; then
  tables=$(sql -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM [$DB_NAME].sys.tables" | tr -d '[:space:]')
  echo "$DB_NAME is present: $tables tables"
else
  echo "$DB_NAME is NOT present on volume $VOLUME."
  echo "Load it with: ./clone.sh --reuse-bacpac  (or ./clone.sh with SRC_PWD set)"
  exit 1
fi
echo "Local database: Server=localhost,$LOCAL_PORT;Database=$DB_NAME;User Id=sa;Password=<LOCAL_SA_PASSWORD>;TrustServerCertificate=True"
