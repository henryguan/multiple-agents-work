# multiple-agents-work

Running multiple agents means several coding sessions work at once, each on its own task, and you review and merge the results. You act like a tech lead: split the work, hand it out, check it.

There are two common setups:

- **You coordinate:** you open several sessions yourself, one per task. Each gets a **git worktree**, a separate folder and branch of the same repo, so they can't overwrite each other's files.
- **A lead agent coordinates:** you give one agent a big task. It starts helper agents ("subagents") and combines their reports.

## Working example: three agents, one repo

I made `setup-demo.sh`, which creates a small order service with three unfinished jobs: a pricing bug, a CSV export and order validation. Each job has failing tests that define "done". I tested the script, worktrees, merges and cleanup using my own hand-written fixes, but I didn't run live agents on it.

**1. Create the project**
```bash
bash setup-demo.sh
cd shop-demo
python3 -m unittest   # all 7 tests fail
claude                # accept the trust prompt, then exit
```

**2. Start one agent in each of three terminals**, all from `shop-demo`
```bash
claude --worktree pricing      # terminal 1
claude --worktree export       # terminal 2
claude --worktree validation   # terminal 3
```

**3. Give each agent its own task.** For terminal 1:

> Fix shop/pricing.py so tests/test_pricing.py passes. Only edit that file. Run `python3 -m unittest tests.test_pricing`, then commit.

Use the same prompt in the other two, swapping `pricing` for `export` or `validation`. When an agent finishes, exit and choose to **keep** the worktree.

**4. Review and merge** from the main folder
```bash
git diff main...worktree-pricing   # repeat for the other two
git merge worktree-pricing
git merge worktree-export
git merge worktree-validation
python3 -m unittest                # all 7 should pass
```

**5. Clean up** (repeat for each name)
```bash
git worktree remove .claude/worktrees/pricing
git branch -d worktree-pricing
```

## Q&A: common questions from a new developer

**Q (new developer): Do I have to use `claude --worktree pricing`? What really happens?**
No. It is a shortcut for plain git plus launching Claude. Manually:
```bash
git worktree add -b worktree-pricing .claude/worktrees/pricing   # new branch + folder
cd .claude/worktrees/pricing && claude
```
The new folder has a small `.git` file pointing back to the main repo's `.git/worktrees/pricing/`. History is shared; only working files, index and HEAD are separate. Inspect with `git worktree list`.

**Q (new developer): I ran `claude --worktree export` but cannot find `.claude/worktrees/export`.**
The worktree goes under `.claude/` of the git repo you launched from. If `shop-demo` is its own repo nested inside another, launching from the outer folder creates the worktree there, without the demo code. Run it from `shop-demo`.

**Q (new developer): Claude fixed the code, but I see no change in `shop-demo`.**
The fix is committed on branch `worktree-pricing`, and `shop-demo` is on `main`. A clean `git status` inside the worktree is normal because the change is committed. Compare with `git diff main...worktree-pricing`, then `git merge worktree-pricing` to bring it in.

**Q (new developer): Will `/exit` ask whether to keep the worktree?**
Depends on its state, not on the exit method:
- Has work (changed files or new commits): you are asked keep or remove.
- Clean and unnamed session: removed silently, with its branch.
- Clean and named session: you are asked.

Commit before exiting if the worktree matters.

**Q (new developer): How do I come back to a kept worktree, and where is the session ID?**
Resume from the main checkout: `claude --worktree pricing --resume <session-id>`. Sessions are saved per launch directory under `~/.claude/projects/`, so `claude --resume` run from inside the worktree folder shows no picker, because its folder is empty. Run it from `shop-demo` instead, or find the ID with `ls -t ~/.claude/projects/<shop-demo folder>/` (the newest `.jsonl` filename). `claude --continue` resumes the latest session in the current folder.

## Avoiding merge conflicts

Worktrees isolate files while agents work, but the branches still have to be merged. If two agents edit the same lines, git stops at merge time. Conflict risk is decided when you plan the split, not by the tooling.

**Q (new developer): Agents work on different branches. Won't their code conflict when merged back? What is the best practice?**
Yes, it can. Best practices:

1. **Split by file or module, not by feature.** Tell each agent which files it may edit.
2. **Keep tasks small and independent.** If B needs A's output, run them in order or use one agent.
3. **Isolate shared files** (routers, config, lockfiles, `__init__.py`, manifests). Let one agent or you own them.
4. **Give each agent a check it can run**, such as failing tests. After each merge, run the full suite: two clean merges can still break each other.
5. **Merge one branch at a time and update the next first** (`git rebase main` or `git merge main`). Conflicts then appear in small pieces, and the agent that wrote the code can resolve them.
6. **Branch from an up-to-date base and keep branches short-lived.**
7. **Start with two or three agents.** Your review and merge time is the limit.
8. **Review each diff** (`git diff main...worktree-x`) before merging. Agents can edit outside their assigned files.

Worktrees fix isolation, not coordination. If the work can't be split cleanly, use fewer agents, or a lead agent that sequences the steps.

## Letting a lead agent do it

| Tool | How to start |
|---|---|
| Claude Code | Ask: "Use three subagents in separate worktrees, one per failing test file." `claude agents` shows your background sessions on one screen. |
| Codex | Ask for it directly: below its Ultra level, delegation needs an explicit request. The app also has built-in worktree support. |
| Copilot CLI | `/fleet Fix the three failing test files, one subagent per file`. Its subagents work in one shared set of files, so give each a different file. |

You can also mix tools. Create a folder with `git worktree add ../shop-export -b export`, then run `codex` or `copilot` inside it.

## What makes it work

- **Split by file:** two agents editing the same code just moves the work into merge conflicts.
- **Give each agent a check it can run**, such as tests. Otherwise you become the tester for all of them.
- **Keep dependent steps in order:** if B needs A's result, use one agent.
- **Start with two or three:** your review time becomes the limit, and usage multiplies with each agent.

An easy first try on your own repo is one agent building a feature while another reviews a different branch without editing anything.

Sources: [Claude Code: run agents in parallel](https://code.claude.com/docs/en/agents), [Claude Code: worktrees](https://code.claude.com/docs/en/worktrees)