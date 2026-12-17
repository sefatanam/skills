---
name: metasonic-one2-sefat
description: Clone the metasonicOne2_Sefat dev SQL Server database into a local Docker SQL Server container. Use when the user wants to copy, replicate, refresh or restore metasonicOne2_Sefat locally, after a restart, or when a local copy of the dev database is needed.
metadata:
  author: sefatanam
  version: "1.0.0"
---

# metasonicOne2_Sefat local clone

Copies the dev database from the shared SQL Server into a local Docker container, using a bacpac (schema + data) exported with `sqlpackage`. The result is on `localhost,14331`, database `metasonicOne2_Sefat`, login `sa`.

## Steps

1. Check Docker is running (`docker info`). If it is not, ask the user to start Docker Desktop or kiri.
2. Check `sqlpackage` and a .NET 10 runtime. The script installs `microsoft.sqlpackage` if it is missing. `sqlpackage` 170.x needs .NET 10; on macOS with Homebrew, `brew install dotnet@10` provides it, and the script sets `DOTNET_ROOT` from that when present.
3. Get the source connection details from the user. Never write them to a file, a memory or a commit:
   - `SRC_SERVER`: the host from the dev connection string (for example, the `Server=` value).
   - `SRC_PWD`: the `sa` password. If it is not in the environment, the script prompts for it. Do not echo it back or put it on a command line that is logged.
4. Run the script:
   ```bash
   scripts/clone.sh                  # export from source, then import locally
   scripts/clone.sh --reuse-bacpac   # import the bacpac from the last export
   ```
   The bacpac is written to `~/Documents/db-dumps/metasonicOne2_Sefat.bacpac`. Use `--reuse-bacpac` after a PC restart, when the source is unreachable, or when the bacpac is recent enough.
5. Report the row and table counts the script prints. To compare with the source, count rows on both servers (`sys.partitions`, `index_id IN (0,1)`). A correct clone matched 37 tables and 126,804 rows on the last run.

## Local connection

- Container: `metasonicone2-local`, image `mcr.microsoft.com/mssql/server:2022-latest`, volume `metasonicone2-data`.
- Host port: `14331` (override with `LOCAL_PORT`). Container port 1433.
- Login: `sa`. Password: `LOCAL_SA_PASSWORD`, default `Metasonic!Local2026`. This is a local-only dev password.
- Query it: `docker exec -e SQLCMDPASSWORD=... metasonicone2-local /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C -Q "..."`.

## After a PC restart

The container uses `--restart unless-stopped`, so it comes back with Docker after a reboot. If it is stopped, the script runs `docker start` on it. The data lives in the `metasonicone2-data` volume, so the database survives restarts. `--reuse-bacpac` is only needed to replace the local copy with the last export.

## Notes

- The script drops and recreates the local `metasonicOne2_Sefat`. It never touches the source database; the export is read-only.
- Imports use the Developer edition. `ACCEPT_EULA=Y` is set by the script.
- If the local port is busy, set `LOCAL_PORT` to another free port.
- `/opt/mssql-tools18/bin/sqlcmd` is bundled in the SQL Server image, so no local `sqlcmd` install is needed.
