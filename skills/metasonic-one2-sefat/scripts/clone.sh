#!/usr/bin/env bash
# Clones the metasonicOne2_Sefat dev database into a local SQL Server container.
#
# Usage:
#   SRC_PWD=... ./clone.sh              # export from source, then import locally
#   ./clone.sh --reuse-bacpac           # skip export, import the existing bacpac
#
# Secrets are read from the environment or prompted for; they are never written to disk.
set -euo pipefail

DB_NAME="metasonicOne2_Sefat"
CONTAINER="metasonicone2-local"
IMAGE="mcr.microsoft.com/mssql/server:2022-latest"
LOCAL_PORT="${LOCAL_PORT:-14331}"
LOCAL_SA_PASSWORD="${LOCAL_SA_PASSWORD:-Metasonic!Local2026}"
DUMP_DIR="${DUMP_DIR:-$HOME/Documents/db-dumps}"
BACPAC="$DUMP_DIR/$DB_NAME.bacpac"
SQLCMD="/opt/mssql-tools18/bin/sqlcmd"

REUSE=0
[[ "${1:-}" == "--reuse-bacpac" ]] && REUSE=1

export PATH="$PATH:$HOME/.dotnet/tools"
if [[ -z "${DOTNET_ROOT:-}" ]] && command -v brew >/dev/null 2>&1 && [[ -d "$(brew --prefix dotnet@10 2>/dev/null)/libexec" ]]; then
  export DOTNET_ROOT="$(brew --prefix dotnet@10)/libexec"
  export DOTNET_ROLL_FORWARD=LatestMinor
fi

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing: $1 ($2)" >&2; exit 1; }; }
need docker "install Docker Desktop or kiri, and start it"
docker info >/dev/null 2>&1 || { echo "Docker is not running" >&2; exit 1; }
if ! command -v sqlpackage >/dev/null 2>&1; then
  need dotnet "install .NET 10 SDK/runtime"
  dotnet tool install -g microsoft.sqlpackage
fi

echo "==> Local SQL Server container"
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
  if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER"; then
    docker start "$CONTAINER" >/dev/null
  else
    docker run -d --name "$CONTAINER" --restart unless-stopped -e ACCEPT_EULA=Y -e MSSQL_SA_PASSWORD="$LOCAL_SA_PASSWORD" \
      -e MSSQL_PID=Developer -p "$LOCAL_PORT:1433" -v metasonicone2-data:/var/opt/mssql "$IMAGE" >/dev/null
  fi
  echo "waiting for SQL Server to accept logins"
  for _ in $(seq 1 60); do
    docker exec -e SQLCMDPASSWORD="$LOCAL_SA_PASSWORD" "$CONTAINER" "$SQLCMD" -S localhost -U sa -C -Q "SELECT 1" >/dev/null 2>&1 && break
    sleep 2
  done
fi

if [[ $REUSE -eq 0 ]]; then
  if [[ -z "${SRC_SERVER:-}" ]]; then read -r -p "Source SQL host (from the connection string): " SRC_SERVER; fi
  if [[ -z "${SRC_PWD:-}" ]]; then read -r -s -p "Source sa password: " SRC_PWD; echo; fi
  mkdir -p "$DUMP_DIR"
  echo "==> Exporting $DB_NAME from $SRC_SERVER to $BACPAC"
  rm -f "$BACPAC"
  SRC_PWD="$SRC_PWD" sqlpackage /Action:Export \
    /SourceServerName:"$SRC_SERVER" /SourceDatabaseName:"$DB_NAME" \
    /SourceUser:"${SRC_USER:-sa}" /SourcePassword:"$SRC_PWD" \
    /SourceTrustServerCertificate:True /TargetFile:"$BACPAC"
fi

[[ -f "$BACPAC" ]] || { echo "no bacpac at $BACPAC; run without --reuse-bacpac first" >&2; exit 1; }

echo "==> Replacing local database $DB_NAME"
docker exec -e SQLCMDPASSWORD="$LOCAL_SA_PASSWORD" "$CONTAINER" "$SQLCMD" -S localhost -U sa -C -Q \
  "IF DB_ID(N'$DB_NAME') IS NOT NULL BEGIN ALTER DATABASE [$DB_NAME] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$DB_NAME]; END"

echo "==> Importing bacpac into localhost,$LOCAL_PORT"
sqlpackage /Action:Import /SourceFile:"$BACPAC" \
  /TargetServerName:"localhost,$LOCAL_PORT" /TargetDatabaseName:"$DB_NAME" \
  /TargetUser:sa /TargetPassword:"$LOCAL_SA_PASSWORD" /TargetTrustServerCertificate:True

echo "==> Verifying"
docker exec -e SQLCMDPASSWORD="$LOCAL_SA_PASSWORD" "$CONTAINER" "$SQLCMD" -S localhost -U sa -C -W -h -1 -Q \
  "SELECT 'tables', COUNT(*) FROM [$DB_NAME].sys.tables"
echo "Local database ready: Server=localhost,$LOCAL_PORT;Database=$DB_NAME;User Id=sa;Password=<LOCAL_SA_PASSWORD>;TrustServerCertificate=True"
