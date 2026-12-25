# session-wrap-up repository instructions

Follow the
[Portable Agent Authoring](https://github.com/AgentTooling/portable-agent-authoring)
guides, especially *Agent toolkit repositories*, for every skill or harness
change.

- Edit the skill only under `.agents/skills/session-wrap-up/`. It is the only
  install source.
- Regenerate `.claude/skills/session-wrap-up/` as a byte-identical
  full-directory mirror after every change, and never edit it on its own:
  `rm -rf .claude/skills/session-wrap-up && cp -a .agents/skills/session-wrap-up .claude/skills/`.
- No skill may fetch this repository's files over raw HTTP.
- Keep `SKILL.md` under 24,000 bytes (`agy` truncates beyond that; CI checks
  it).
- `scripts/repo-check.sh` must stay read-only, except that `--fetch` updates
  remote-tracking refs. It must pass `shellcheck` and run on bash 3.2 with the
  macOS and the GNU tools. A check that can't run must say so: silence means
  "nothing found".
- Add a case to `tests/repo-check-test.sh` for every change to the script.
- When you change what needs the user's yes, or the Goal Ledger rules, update
  `SKILL.md` and `README.md` together.
- Update `AGENT-INSTALL.md` and `README.md` whenever discovery, invocation, or
  installation changes, and keep `tests/contract-test.sh` in step with the
  contract. Run it after committing; it clones `HEAD`.
- For a release, change the pinned tag in `README.md` first, then tag that
  commit.
- Dogfooding collision: with session-wrap-up installed globally, every harness
  also sees this repository's skill. Claude Code and Cline prefer the global
  copy (your edits seem to have no effect), Codex lists both, and Gemini CLI
  and OpenCode prefer the workspace copy. Test changes in a fresh session with
  the global copy temporarily removed or disabled.
