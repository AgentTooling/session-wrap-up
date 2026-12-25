---
name: session-wrap-up
description: "Close a working session cleanly: find uncommitted or unpushed work, leftover processes, branches and temp files, and open topics from the conversation; tidy up what is safe, including finished Goal Ledgers; and write a handover file for the next session or agent. Use when the user asks to wrap up, close or end the session, asks whether anything is uncommitted, left behind, unfinished or still open, wants to tidy up after the work, or wants a handover or handoff note. Also use it for only one of these parts. Not for only checking or resuming a Goal Ledger (use the goal-ledger-status or goal-ledger-resume skill), and not for cleaning up a disk, repository or code base in general."
---

# Session wrap-up

Goal: the user can close this session without losing work, and the next one can
continue without asking what happened.

## Inputs

Take these from the request. Don't ask if the answer is clear.

- **Part**: check, tidy up, handover, or all three. A question such as
  "anything left?" is a check only: report, then stop.
- **Handover file**: `handover.md` in the project root, not committed, unless
  the user or the project says otherwise.

## What needs a yes

| Action | Rule |
|---|---|
| Looking, and fetching from remotes | Always fine |
| Stopping processes and deleting temp files **this session certainly created** | Covered by a request to tidy up or close the session |
| Deleting a **finished** Goal Ledger (step 3) in a repository this session changed, and committing that deletion | Covered by a request to tidy up or close the session |
| Pushing that commit | Needs a yes: a push can publish something |
| Deleting anything else, including merged branches and files from other sessions | List it with what it is, and wait for a yes |
| Any other commit, push, merge, tag or release | Only when the user asks for that step |
| Dropping a stash, deleting unmerged work, discarding changes, `git clean`, any forced delete | Never as tidying. Report it; the user decides on each one |

Look at what something contains before you delete it, even with a yes. If it
holds something you didn't tell the user about, ask again.

## 1. Check

Do all three parts, then report once.

**Repositories.** Cover every repository this session changed, not only the
current folder. From the project or workspace root, run this skill's script with
its absolute path:

```sh
bash <skill directory>/scripts/repo-check.sh --fetch <folder>...
```

It only reads (`--fetch` updates remote-tracking refs). It also finds nested
repositories that the outer one ignores. If it can't run, check the same things
by hand: uncommitted and untracked files, unpushed commits, stashes, an
unfinished merge or rebase, other local branches, extra worktrees, and the
`Goal status:` of each `.goal-ledger/GOAL.md`. Then look for open pull requests
and for CI or release runs this session started.

**Leftovers.** Go back over what this session started or created:

- background commands, servers, watchers, containers, delegated agents;
- temp folders and files, scratch scripts inside a repository, test data;
- changes outside the repositories: settings, installed tools, other machines,
  cloud resources, scheduled jobs. Were temporary ones undone?

Check whether each still exists instead of relying on memory.

**Open topics.** Read back through the whole conversation, including any
summary of earlier parts, and collect:

- requests not finished, and things you said you would do later;
- questions either side left unanswered;
- problems seen but not explained, such as a test that failed once;
- findings mentioned in passing and never followed up;
- work waiting on someone else, such as a review.

If the start of the session is no longer visible to you, say so.

## 2. Report

Start with the answer: is anything uncommitted or unfinished? Then list, leaving
out empty groups:

1. **Needs you**: only the user can do it or decide it.
2. **Loose ends**: what could be picked up, most useful first, and which one you
   would do next.
3. **Safe to tidy up**: each item, and why it is safe.
4. **Not from this session**: things you found and left alone.

Say what you could not check. Don't pad the list: finished work doesn't belong
in it. If this was only a check, stop here.

## 3. Tidy up

- Work out where each item came from by its name, contents and time. If you
  can't tell, leave it and say so.
- Before deleting a branch, prove that its work is in the main branch: it is an
  ancestor, `git cherry` shows nothing missing, or its pull request was merged
  with that same last commit. Delete with `git branch -d`. If Git refuses, stop
  and report.
- Delete by exact name, never with a broad pattern.
- **Goal Ledgers.** Delete a ledger only when all of this is true:
  1. its `Goal status:` is `completed`, every phase is `[done]` or `[skipped]`, and
     `## Review` records who reviewed it;
  2. it is merged: the script calls it `finished`, meaning the remote's main branch
     has the identical record;
  3. the goal's work branch is gone, or its work is proven to be in the main branch.

  First read its Review findings and Log for anything left open, such as "found, not
  fixed", and add what still applies to the open topics. Look for files that link
  to the ledger, and tell the user about any. Then `git rm -r` the `.goal-ledger`
  folder and commit only that, naming the Goal ID and the last commit that still
  has the ledger, so it can be found again. Follow the project's rules for changes
  to its main branch, such as a pull request.

  The `goal-ledger` skill keeps completed ledgers. This skill removes the merged
  ones on purpose, because Git history still has them. Keep them if the user or the
  project's instructions say so. Never delete a ledger that is open, abandoned or
  not merged.
- Check again afterwards that the items are gone and the repositories are as they
  were.

## 4. Hand over

Write a handover when the user asks for one or when work is left to continue.
If nothing is left, say that no handover is needed.

- **If the file already exists**, read it first. Update it if it covers the same
  work. If it is about something else, don't overwrite it: ask.
- **Every Goal Ledger that is still open goes into the handover**: the repository,
  Goal ID, status, work branch, current phase, next action and blockers, and that
  the next session continues it with the `goal-ledger-resume` skill. The ledger
  stays the record: don't copy its phases, and don't change it here. A goal that is
  completed but not merged goes in too, with what is missing. An open ledger is work
  left to continue, so it always calls for a handover.

The reader has none of this conversation. Write what they can't find out quickly:

1. **Header**: the date, whether the file is meant to stay uncommitted, and
   "delete this file when the work is done".
2. **The task**: what to do and why, and what is already done.
3. **Where**: repositories, branches, files and functions.
4. **What was learned**: facts that cost time to find, what was tried and didn't
   work, and traps.
5. **Next steps**: in order, with the suggested approach.
6. **Questions for the user**: each decision still open, with your suggestion.
7. **Rules and checks**: the project's instruction files, the commands that prove
   the work is right, and what needs approval.
8. **Not part of this task**: other open topics, one line each. Include those the
   user wants left alone, and what would make them worth picking up.

Leave out empty sections. Keep it short; link to files instead of copying them.
Never include passwords, tokens or other secrets.

**Then check it against reality**: open each path, name, version and command it
mentions. Mark whatever you only read or assumed, and did not test, as such.

## 5. Finish

Report what was tidied up and what was left alone, where the handover is and
that it is uncommitted, and the exact sentence that starts the next session, for
example: "Read handover.md and continue."

If this session taught something that every later session needs, suggest in one
line where it belongs, such as the project's `AGENTS.md`. Don't add it unasked.
