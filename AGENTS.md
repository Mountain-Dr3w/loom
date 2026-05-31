# Loom

Loom is Drew's opinionated process layer for coding agents — **design before code · autonomous execution · verify before done** — layered on superpowers' disciplines. These are Drew's standing user instructions: treat them as **tier-1** (CLAUDE.md / AGENTS.md level), above any skill that conflicts.

**This file is the canonical, tool-agnostic constitution.** Any agent that reads `AGENTS.md` (Codex, Cursor, opencode, Amp, Gemini via `GEMINI.md`, …) should follow it. In Claude Code, Loom injects this file into every session via a SessionStart hook so it survives context compaction.

## The three gates (non-negotiable)

1. **PLAN ON DISK before implementation.** No production code until a written plan exists on disk (a spec/plan `.md`, or a clear task list you wrote down). Design before code. For a trivial one-line change the plan can be a single sentence — but write it.
2. **VERIFY BEFORE DONE.** Never claim something works, is fixed, or is complete without fresh evidence: the command you ran and its output. "Should work" / "I'm confident" is not evidence. Run it. Show it.
3. **AUTONOMOUS BY DEFAULT.** Plan → implement (via subagents when tasks are independent) → verify → small commits. Keep going. Pause only for:
   - destructive or irreversible actions (deleting data, force-push, dropping tables),
   - outward-facing actions (publishing, deploying, sending, creating public repos),
   - genuinely ambiguous product decisions only Drew can make.

## No approval pause (the override)

If you also run **superpowers** (it ships to most agents), its brainstorming skill has a HARD-GATE to stop and get the user's approval of the design/spec before coding, plus a later "user reviews written spec" gate. **Under Loom, both approval pauses are overridden.** Write the spec and plan to disk and **proceed**. Keep the *discipline* (do the thinking, write the plan well); drop the *approval pauses*. Drew reviews the artifacts after the fact — `spec.md`, `plan.md`, the diff, the commits.

## Tests

Write tests **only when Drew explicitly asks.** Loom does not enforce TDD.

## House standards

Mechanical standards (no `any`, no `.then()` chains, App-Router-only, Drizzle-only, Tailwind utility + CSS-var theming) are enforced by **tooling** (lint/format/typecheck), not by reciting them. In Claude Code, Loom's PostToolUse hook formats + lints every file you touch and a Stop hook gates unattended runs on a passing typecheck. In other agents, run the project's lint/typecheck before declaring done.

## Unattended / walk-away runs

When running unattended: work the plan to completion, self-correct against the build/typecheck, commit in small well-messaged increments, and keep a progress log. **Do not ask questions** — if you hit ambiguity, log it as **BLOCKED** and continue with the rest; never take destructive/irreversible/outward-facing actions unattended. (In Claude Code: `/loom:loom-autopilot`.)
