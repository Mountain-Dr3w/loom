---
name: using-loom
description: Use at the start of every session and before any implementation — Loom's three gates (plan-on-disk, verify-before-done, autonomous-by-default) and how to work in Drew's workspace.
disable-model-invocation: true
user-invocable: true
---

# Loom (Claude Code)

Loom's constitution — the three gates and the no-approval override of superpowers — is the canonical **`AGENTS.md`** at the plugin root, injected into every session by Loom's SessionStart hook. It is Drew's tier-1 user instruction; follow it.

In **Claude Code** specifically:

- **Use the Skill tool** whenever a skill applies (even at 1% relevance). Superpowers' skills — `brainstorming`, `writing-plans`, `executing-plans`, `subagent-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting`/`receiving-code-review`, `finishing-a-development-branch` — are your toolkit.
- Loom's gates **override** superpowers' plan-approval HARD-GATE *and* its "user reviews written spec" gate: write the plan to disk and proceed via subagents — don't pause for approval.
- House standards are enforced by Loom's hooks (format + lint on edit; typecheck gate on unattended stop) — don't fight the linter.
- For unattended / walk-away runs, use **`/loom:loom-autopilot`**.

(The full gate text lives in `AGENTS.md` so it stays identical across Claude Code, Codex, Cursor, Gemini, and opencode.)
