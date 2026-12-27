# homebrew-agenticos (`v1.2.1`)

Homebrew tap template for [AgenticOS](https://github.com/madlouse/AgenticOS) — the unhobbled cross-harness project physics and two-tier progressive memory micro-kernel (`Node.js >= 22.5.0`, built-in `node:sqlite`).

## Private Source, Bundled Tarball Distribution

AgenticOS source (`madlouse/AgenticOS`) is private. Homebrew installs from bundled offline-verifiable release tarballs published to the public tap release surface:

- Package tarball URL: `https://github.com/madlouse/homebrew-agenticos/releases/download/v<version>/agenticos-<version>.tgz`
- Formula: `madlouse/homebrew-agenticos/Formula/agenticos.rb`
- Bundled runtime closure: strictly 2 runtime dependencies (`@modelcontextprotocol/sdk` and `yaml`), verified with `npm install --offline` during `brew install`.

## Install

```bash
brew tap madlouse/agenticos
brew install agenticos
```

Homebrew installs two executables on your `PATH`:

- `agenticos` — Unified operator & agent CLI (`register`, `discover`, `boot`, `status`, `init-entry`, `sync`, `doctor`, `worktree`, `recall`, `record`, `verify`, `attest-review`, `closeout-check`, `mcp`)
- `agenticos-mcp` — Silent stdio MCP server shim (exposing the 7-tool `<= 6.5 KB` MCP surface while suppressing Node `ExperimentalWarning` on `stderr` and preserving `NODE_OPTIONS` / `AGENTICOS_WORKSPACE`)

## Post-Install Setup (`v1.2+`)

1. Set `AGENTICOS_HOME` in `~/.zshrc` or `~/.bashrc` (and optionally `launchctl setenv AGENTICOS_HOME ...` for macOS GUI apps):
   ```bash
   mkdir -p "$(brew --prefix)/var/agenticos"
   export AGENTICOS_HOME="$(brew --prefix)/var/agenticos"
   ```

2. Sync MCP server configurations across **Claude Code**, **Codex CLI**, **Cursor**, **Gemini**, **Hermes Agent**, and (when `~/.gemini/config` or `~/.gemini/antigravity` exists or `--harnesses antigravity` is passed) **Antigravity** (comment-preserving YAML CST edit for Hermes, non-destructive `lstat` per-skill symlinks across all 7 skill directories if `--skills-dir` is supplied):
   ```bash
   agenticos sync --home "$AGENTICOS_HOME"
   ```

   Or register `agenticos-mcp` manually per harness:
   ```bash
   # Claude Code
   claude mcp add agenticos -s user -e AGENTICOS_HOME="$AGENTICOS_HOME" -- agenticos-mcp

   # Codex CLI
   codex mcp add --env AGENTICOS_HOME="$AGENTICOS_HOME" agenticos -- agenticos-mcp

   # Gemini CLI
   gemini mcp add -s user -e AGENTICOS_HOME="$AGENTICOS_HOME" agenticos agenticos-mcp
   ```

   For Cursor (`~/.cursor/mcp.json`):
   ```json
   {
     "mcpServers": {
       "agenticos": {
         "command": "agenticos-mcp",
         "args": [],
         "env": {
           "AGENTICOS_HOME": "/absolute/path/to/your/AgenticOS-workspace"
         }
       }
     }
   }
   ```

3. Verify runtime health (`node:sqlite`, harness configs, skill shadows, worktree leases, legacy repo/host hook/skill hints):
   ```bash
   agenticos doctor --home "$AGENTICOS_HOME" --json
   ```

4. Register or upgrade repositories:
   ```bash
   # Upgrade an existing v0.7.4 project to v1.2 clean contract & thin-pointer entry files
   agenticos register /path/to/project --upgrade-v1
   agenticos init-entry --project <project_id>

   # Or onboard a third-party / strict monorepo with 0-byte in-repo footprint
   agenticos register /path/to/repo --local-only
   ```

## Upgrade

```bash
brew update && brew upgrade agenticos
agenticos --version
agenticos doctor
```

Restart long-lived AI IDE/CLI sessions after upgrading so they spawn the updated `agenticos-mcp` binary (`1.2.1`). For existing `v0.4.x` / `v0.7.4` macOS workstations, follow the full backup, dual-track compatibility, and rollback procedure in [`../docs/upgrade-v0-to-v1.md`](../docs/upgrade-v0-to-v1.md).
