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