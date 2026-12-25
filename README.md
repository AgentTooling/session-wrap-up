# session-wrap-up

A skill for the end of a working session with a coding agent. It answers "is
anything uncommitted, left behind or still open?", tidies up what is safe, and
writes a handover file, so the next session, yours or another agent's, can
continue without asking what happened.

The skill installs into Antigravity CLI, Codex, Claude Code, Gemini CLI,
Cline, and OpenCode.

## What it does

| Part | What happens |
| --- | --- |
| **Check** | Looks through every repository the session changed, the processes and temp files it started, and the whole conversation for unfinished requests, unanswered questions and unexplained failures |
| **Tidy up** | Removes what the session created and no longer needs, after proving that nothing is lost |
| **Hand over** | Writes `handover.md`: the task, what was learned, the next steps, the open questions, and what needs approval |

Ask for all three or for only one. A question such as "anything left?" is only
a check, and changes nothing.

### What needs your yes

- **Covered by "tidy up" or "close the session":** stopping processes and
  deleting temp files this session certainly created, and removing finished
  Goal Ledgers (see below).
- **Asked first:** deleting anything else, including merged branches; every
  push, because a push can publish something; every other commit, merge, tag or
  release.
- **Never done as tidying:** dropping a stash, deleting unmerged work,
  discarding changes, `git clean`, or any forced delete.

These are instructions to your agent, not a security boundary. Use your
harness's permission settings for hard limits.

### Goal Ledgers

If you use [goal-ledger](https://github.com/AgentTooling/goal-ledger), the skill
also looks after the `.goal-ledger/` folders in the repositories of the session:

- **Completed, reviewed and merged** ledgers are deleted in a commit of their
  own, which names the last commit that still has the ledger. The goal-ledger
  skill itself keeps completed ledgers. This skill removes them on purpose,
  because Git history still has them. To keep yours, say so in the project's
  `AGENTS.md`.
- **Open** ledgers, and completed ones that are not merged, go into the
  handover.
- **Abandoned** ledgers are left alone.

Without Goal Ledgers, this part does nothing.

### The check script

`scripts/repo-check.sh` finds every repository under a folder, also nested ones
that the outer repository ignores, and prints only what needs a look:
uncommitted files, stashes, extra worktrees, unfinished merges or rebases,
commits on no branch, branches that are ahead, behind or never pushed, branches
that may be deleted, missing remotes, and Goal Ledger status. It changes
nothing; `--fetch` updates remote-tracking refs only.

```text
/work/shop/api
  uncommitted: 1 files
     M README.md
  main: ahead 1 of origin/main
  other branch fix/rounding: everything is in origin/main
12 repositories checked, 1 need a look
```

## Requirements

- `git`
- `bash` 3.2 or later for the script. Without it, the agent checks by hand.

Tested on macOS and Linux.

## Install

Installation is agent-guided only; there are no install scripts. Paste this
into Antigravity CLI, Codex, Claude Code, Gemini CLI, Cline, or OpenCode:

```text
Install session-wrap-up. Using git with my existing credentials (do not
download raw files or archives), clone https://github.com/AgentTooling/session-wrap-up
at tag v0.1.0 with --depth 1 and git's terminal prompt disabled
(GIT_TERMINAL_PROMPT=0) into a new temporary directory outside any project;
a "not a commit" warning about the tag is normal. If the clone fails for lack
of credentials, stop and tell me how to sign in. Then read AGENT-INSTALL.md
from that clone and follow it exactly. Merge with—never blindly overwrite—any
existing files, ask me which harnesses to install for, and report every file
you created or changed.
```

This prompt pins release `v0.1.0`. To install another release, change the
tag; to track the default branch, drop `at tag v0.1.0`. On a fork, mirror, or
enterprise host, substitute the remote you clone from.

**What the prompt does:** your agent clones this repository with your own git
credentials and executes [AGENT-INSTALL.md](./AGENT-INSTALL.md), the
authoritative install contract. It writes only the skill directory, to these
user-global paths, and changes no instruction files and nothing in your repos:

| Harness | Skill destination |
| --- | --- |
| Antigravity CLI (`agy`) | `~/.gemini/antigravity-cli/skills/session-wrap-up/` |
| Claude Code | `~/.claude/skills/session-wrap-up/` |
| Codex, Gemini CLI, Cline, OpenCode | `~/.agents/skills/session-wrap-up/` |

AGENT-INSTALL.md also covers update and uninstall.

## Usage

Say it in your own words, in the session you want to close:

- "Wrap up this session."
- "Is anything uncommitted or left behind?"
- "Leave a handover for the next session."

Or call the skill by name:

- `agy`, Claude Code, Cline: `/session-wrap-up`
- Codex: type `$` and select `session-wrap-up`
- OpenCode: `@session-wrap-up`
- Gemini CLI: name the skill in the prompt

Start the next session with "Read handover.md and continue."

## Repository layout

```text
AGENT-INSTALL.md                     # install contract (authoritative)
AGENTS.md                            # contributor instructions
CLAUDE.md                            # @AGENTS.md bridge for Claude Code
.gemini/settings.json                # points Gemini CLI at AGENTS.md
.agents/skills/session-wrap-up/      # authoritative skill (the only install source)
  SKILL.md
  scripts/repo-check.sh
.claude/skills/session-wrap-up/      # generated byte-identical mirror
tests/repo-check-test.sh             # runs the script on made-up repositories
tests/contract-test.sh               # install-contract walk-through for CI
```

## Development

```sh
shellcheck .agents/skills/session-wrap-up/scripts/repo-check.sh tests/*.sh
diff -r .agents/skills .claude/skills
tests/repo-check-test.sh
tests/contract-test.sh      # walks AGENT-INSTALL.md against a scratch HOME
```

The contract test clones the committed `HEAD` of this checkout, so commit
first. Set `REMOTE` and `TAG` to test a published release instead. CI runs
all of these on Linux and macOS.

## License

This repository is licensed under [0BSD](LICENSE).
