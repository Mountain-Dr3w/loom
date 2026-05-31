# Installing Loom

Loom has two parts:

1. **The plugin** (this repo) — ships the SessionStart bootstrap, the format/lint hook, the verification gate, and the `using-loom` / `loom-autopilot` skills. Installed via the marketplace.
2. **User settings** — sandbox, the deny-floor, and the statusline. Plugins can't ship `settings.json`, so add these once per machine to `~/.claude/settings.json`.

## 1. Install the plugin

```bash
# From any Claude Code session:
/plugin marketplace add Mountain-Dr3w/loom
/plugin install loom@loom
```

`plugin.json` omits `version`, so every commit to `main` auto-updates installed copies (the marketplace pins to the git SHA). Run `/reload-plugins` to pick up changes mid-session.

To develop locally without publishing, point Claude Code at the repo directory — this loads the plugin **with its hooks**:

```bash
claude --plugin-dir ~/Workspace/loom        # one session
# …or register it as a local-path marketplace and install:
/plugin marketplace add ~/Workspace/loom
/plugin install loom@loom
```
Iterate with `/reload-plugins`.

## 2. User settings (`~/.claude/settings.json`)

Add (merge into) the following — the **walk-away** posture: OS-sandboxed bash with auto-allow, a credential/destructive **deny-floor** (defense-in-depth; see [Security notes](#5-security-notes--scope) for what it does and doesn't cover), and a context/cost statusline.

```jsonc
{
  "permissions": {
    "deny": [
      "Read(**/.env)", "Read(**/.env.local)", "Read(**/.env.*.local)",
      "Read(**/.env.development)", "Read(**/.env.production)", "Read(**/.env.staging)",
      "Read(**/.env.test)", "Read(**/.env.dev)", "Read(**/.env.prod)", "Read(**/.env.ci)",
      "Read(~/.ssh/**)", "Read(~/.aws/**)", "Read(~/.config/gcloud/**)",
      "Read(**/*.pem)", "Read(**/id_rsa)", "Read(**/id_ed25519)",
      "Bash(curl * | sh)", "Bash(curl * | bash)", "Bash(wget * | sh)",
      "Bash(sudo rm *)", "Bash(rm -rf /)", "Bash(rm -rf /*)", "Bash(rm -fr /*)", "Bash(rm -rf ~*)"
    ]
  },
  "sandbox": {
    "enabled": true,
    "autoAllowBashIfSandboxed": true,
    "excludedCommands": ["docker *", "gh *", "ssh *", "scp *", "rsync *"],
    "filesystem": { "denyRead": ["~/.ssh", "~/.aws", "~/.config/gcloud", "~/.config/gh", "~/.npmrc", "~/.netrc"] },
    "network": { "allowedDomains": ["registry.npmjs.org", "*.npmjs.org", "github.com", "*.github.com", "*.githubusercontent.com"] }
  },
  "statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh" },
  "worktree": { "baseRef": "head" }
}
```

Then copy [`setup/statusline.sh`](setup/statusline.sh) to `~/.claude/statusline.sh`.

**Toggling the sandbox:** set `sandbox.enabled` to `false` (or run `/sandbox`) if it ever gets in the way. `excludedCommands` are the tools that fail under macOS Seatbelt (Go-based CLIs like `gh`) or are incompatible (`docker`) — they run unsandboxed but are covered by your allowlist.

## 3. Per-project auto-enable (optional)

To turn Loom on automatically for everyone who clones a repo, add to that repo's `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": { "loom": { "source": { "source": "github", "repo": "Mountain-Dr3w/loom" } } },
  "enabledPlugins": { "loom@loom": true }
}
```

This is the same mechanism the `infra` repo uses to share CI workflows.

## 4. Worktrees & parallel agents (optional)

The user settings above set `worktree.baseRef: "head"`, so worktrees Claude creates (via `--worktree`, or subagents with `isolation: worktree`) branch from your **local HEAD** — carrying in-progress, unpushed work — instead of `origin/HEAD`. That's what you want when fanning out autonomous subagents on a feature.

A fresh worktree is a clean checkout, so gitignored files like `.env` / `.env.local` aren't present and `next dev`/`build` break. Drop a `.worktreeinclude` (gitignore syntax) at a project's root to auto-copy them into every worktree:

```text
# <project>/.worktreeinclude
.env
.env.local
```

Only files that **exist, match a pattern, and are gitignored** are copied (tracked files are never duplicated). Also add `.claude/worktrees/` to that project's `.gitignore`. Non-interactive `--worktree -p` runs are **not** auto-cleaned — `git worktree remove` when done.

## 5. Security notes & scope

Loom optimizes for low-friction autonomy on **your own, trusted repositories**. Know the boundaries:

- **The deny-floor is defense-in-depth, not a wall.** `permissions.deny` for `Read(**/.env*)` governs the **Read tool only** — it does not stop `Bash` (`cat .env`). The OS-level `sandbox.filesystem.denyRead` *does* stop bash, but it covers credential *directories* (`~/.ssh`, `~/.aws`, …), not project `.env` files (which sit inside your writable working dir). So the real guards are the sandbox's **cwd-scoped filesystem boundary** and **network allowlist**; the `rm`/`curl|sh` deny strings are best-effort tripwires — string matching can't be exhaustive.
- **`excludedCommands` run UNSANDBOXED, with unrestricted egress.** `gh`, `ssh`, `scp`, `rsync`, `docker` bypass the sandbox (they must, to work) and `network.allowedDomains` does **not** apply to them. Combined with broad `Bash(gh:*)/Bash(ssh:*)/Bash(scp:*)` allows, a prompt-injected session could exfiltrate files. Accepted trade-off for frictionless deploys on **trusted** work — don't run `/loom:loom-autopilot` on a repo you don't trust.
- **Loom's hooks execute the target project's scripts.** `lint-changed.sh` runs the project's local `eslint`/`prettier`; `verify-gate.sh` runs its `typecheck`/`tsc`. Enabling Loom on a hostile repo runs its `package.json` scripts automatically. Only enable Loom on repos you trust.

For untrusted code (e.g. Velveteen's scan targets), use a no-network container/VM — not walk-away autopilot.

## 6. Other coding agents (Codex, Cursor, Gemini, opencode)

Loom's constitution is the tool-agnostic [`AGENTS.md`](AGENTS.md). To use Loom outside Claude Code:

- **Codex / Cursor / opencode / Amp** read `AGENTS.md` natively. For the gates to apply in a project, make sure Loom's `AGENTS.md` is in scope — work in a repo that has one, or import it from your global instructions (e.g. add `@/path/to/loom/AGENTS.md` to your `~/.codex/AGENTS.md` or a project `AGENTS.md`). Install Loom as a plugin (`.codex-plugin/`, `.cursor-plugin/`) to also get the skills.
- **opencode**: add to `opencode.json` → `{"plugin": ["loom@git+https://github.com/Mountain-Dr3w/loom.git"]}`.
- **Gemini CLI**: `gemini-extension.json` + `GEMINI.md` (a symlink to `AGENTS.md`) deliver the constitution.

The hook-based enforcement (format/lint on edit, the typecheck gate) is Claude-Code-specific. In other agents, run the project's lint/typecheck yourself before declaring done — gate #2 (verify before done) still applies.
