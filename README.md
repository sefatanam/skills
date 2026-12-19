# skills

My personal collection of skills for AI coding agents (Claude Code, Cursor, Codex, and others). Skills follow the [Agent Skills](https://agentskills.io/) format and install with the [`skills`](https://github.com/vercel-labs/skills) CLI.

## Install

```sh
# See what's in the collection
npx skills add sefatanam/skills --list

# Install one skill
npx skills add sefatanam/skills --skill act

# Install several skills
npx skills add sefatanam/skills --skill act --skill <other-skill>

# Install every skill
npx skills add sefatanam/skills --all
```

Add `-a claude-code` to install for a single agent only, and `-g` to install globally (user scope) instead of into the current project:

```sh
npx skills add sefatanam/skills --skill act -a claude-code -g
```

## Available skills

### act

Run GitHub Actions workflows locally in Docker with [nektos/act](https://github.com/nektos/act). The skill checks that act and Docker are set up, scopes the run to a single job, passes secrets, variables and event data, does a dry run first, and works out whether a failure is a real bug or a gap between act and GitHub.

**Use when:**

- "Run this workflow locally"
- "Test my CI without pushing"
- "Why does this job fail in CI?"

**Requires:** `act` (`brew install act`) and Docker.

### ms-dev

My code style and review style for the MS project, in one skill: how I write, fix and review ASP.NET Core and Angular 11 code (TypeScript 4.0, RxJS 6, ESLint and Prettier). It covers what the reviewer accepts and sends back (120 merged MRs), and how a senior developer's accepted client MRs are shaped (34 merged MRs). It includes a read-only checker that lints only changed lines. Project-specific details live in gitignored `references/local*.md` files.

**Use when:**

- "Implement this ticket in my code style"
- "Review this branch against my review style"
- "What will the reviewer send back on this change?"
- "Will my changed lines pass lint?"

**Requires:** Python 3, and a checkout with a `ClientApp/.eslintrc.new-code.json` and installed `node_modules` for the checker.

### metasonic-one2-sefat

Clone the `metasonicOne2_Sefat` dev SQL Server database into a local Docker SQL Server container. The script exports a bacpac from the dev server and imports it into `localhost,14331`. The source password is read from the environment or prompted for, and is never stored. `recreate.sh` brings the container back on the existing data volume, or attaches a folder of `.mdf`/`.ldf` files.

**Use when:**

- "Replicate the Sefat database locally"
- "Restore my local metasonicOne2 copy after a restart"

**Requires:** Docker, and a .NET 10 runtime for `sqlpackage` (`brew install dotnet@10`).

## Adding a skill

See [AGENTS.md](AGENTS.md).

## License

MIT
