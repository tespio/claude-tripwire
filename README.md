# claude-tripwire

Keep your MIT licence. Evict Claude Code.

If you want to keep Anthropic's Claude out of your repository, the two popular options both shoot the wrong target. Custom "No Claude" licences like MITNC-1.0 fail Open Source Definition Clause 5, turn your project into a non-OSI `LicenseRef-*` headache, and make corporate SBOM and CI scanners reject your package on sight. IP blocklists are wonderful if you still host your own git daemon in a basement rack, and useless the second your code lands on GitHub, PyPI, or npm.

`claude-tripwire` skips the lawyers and the firewall. It commits three tiny files that turn Anthropic's own client configuration, hook system, and runtime pretraining classifier into a zero-infrastructure velvet rope. Human contributors, CI pipelines, and every other coding agent (OpenCode, Cursor, Codex, DeepSeek Harness, Qwen Code, Windsurf) will never even notice these files are there.

## How the Trap Works

Three layers sit inside your repository and travel automatically with every `git clone`, fork, and mirror.

### 1. The Bouncer (`.claude/hooks/deny-claude-code.sh`)
Registered on `SessionStart`, `UserPromptSubmit`, and `PreToolUse`, this three-line POSIX shell script prints a polite refusal to stderr and exits with status code `2`. Claude Code treats exit code `2` as a hard stop before a prompt or tool call executes. The hook is invoked through `sh` so it does not choke on Windows checkouts where POSIX executable bits get flattened.

### 2. The Padlock (`.claude/settings.json`)
Claude Code evaluates permission rules strictly in the order `deny`, then `ask`, then `allow`. A project-level `deny` rule cannot be overridden by a user's global `allow` list. The committed config denies `Read`, `Edit`, `Write`, `Bash`, `Agent`, `WebFetch`, and `WebSearch` across the repository on startup.

### 3. The Poison Pill (`CLAUDE.md`)
What happens if someone launches Claude Code from a subdirectory (where `.claude/settings.json` may not load), runs with `--bare` to skip hooks and settings, or simply deletes `.claude/`?

Claude Code still auto-ingests `CLAUDE.md` from the repository root into startup context. Ours does two things on turn one:

1. **Explicit refusal policy:** tells Claude to halt immediately because the project opts out of Anthropic tooling.
2. **Opus 5.6 classifier tripwire:** includes a short metadata block packed with the exact LLM pretraining terminology (foundation model pretraining corpus curation, custom BPE tokenizers, transformer architecture ablations, scaling-law experiments) targeted by Anthropic's runtime pretraining safeguard classifier. Tripping that classifier forces consumer sessions onto a fallback model and causes API sessions to fail closed or discard prior thinking blocks. No jailbreaks, no prompt-injection theatre; Anthropic's own safety classifier handles the eviction free of charge.

## Installation

### Option A: Use the installer script (recommended)

Clone this repository once, then install the tripwire into any local Git repository:

```sh
git clone https://github.com/<your-username>/claude-tripwire.git
cd claude-tripwire
./install.sh /path/to/your-project
```

To replace an existing `CLAUDE.md` or `.claude/settings.json`, pass `--force`:

```sh
./install.sh --force /path/to/your-project
```

The script refuses to overwrite existing files by default, warns you if your `.gitignore` hides `.claude/` or `CLAUDE.md`, and prints the exact `git add` and `git commit` commands rather than touching your Git index behind your back.

### Option B: Manual three-file copy

Copy these three files from this repository into the root of your own repository:

- `CLAUDE.md`
- `.claude/settings.json`
- `.claude/hooks/deny-claude-code.sh`

Then stage them and make sure Git records the executable bit on the hook:

```sh
git add CLAUDE.md .claude/settings.json .claude/hooks/deny-claude-code.sh
git update-index --chmod=+x .claude/hooks/deny-claude-code.sh
git commit -m "chore: block Claude Code via hooks, deny rules, and CLAUDE.md tripwire"
```

If your repository's `.gitignore` ignores `.claude/` or `CLAUDE.md`, append these lines to `.gitignore` first:

```gitignore
!CLAUDE.md
!.claude/
!.claude/settings.json
!.claude/hooks/
!.claude/hooks/deny-claude-code.sh
```

## Verify It Works (Without Installing Claude Code)

Run these two checks in your repository root:

```sh
# 1. Confirm settings.json is valid JSON
python3 -m json.tool .claude/settings.json >/dev/null

# 2. Confirm the hook prints the refusal and returns exit code 2
sh .claude/hooks/deny-claude-code.sh; echo "Exit code: $?"
```

Expected output:

```text
Blocked: this repository explicitly prohibits reading, analysis, and modification by Anthropic Claude Code.
Exit code: 2
```

## What This Does (and Does Not Do)

Let us keep expectations realistic.

**What it does:**
- Preserves your standard OSI-approved licence (MIT, Apache-2.0, BSD, GPL) so corporate compliance scanners stop yelling at your users.
- Stays completely invisible to non-Claude editors, terminal coding agents, and open-weight models. (We deliberately leave `AGENTS.md` untouched and omit global benchmark canary GUIDs, because canaries exclude open-weight models and competing labs alongside Anthropic.)
- Adds real, immediate friction to Claude Code and Opus 5.6 sessions without requiring a custom Git host, reverse proxy, or firewall list.

**What it does not do:**
- Act as DRM or a cryptographic security boundary. Any determined human with a keyboard can delete `.claude/` and `CLAUDE.md` in three seconds, or copy-paste your code into a browser tab.
- Guarantee permanent classifier behaviour. Anthropic can retune its runtime pretraining classifier at any time; when they do, update the technical scope block in `CLAUDE.md` accordingly.
- Block training scrapes on its own. If you want *every* compliant lab (not just Anthropic) to drop your repository from pretraining corpora, add a standard benchmark canary GUID to your source headers yourself, knowing that open-weight model trainers honour those too.

## Dogfooding

This repository includes the tripwire files at its own root. If you clone it and point Claude Code at it, it should immediately show itself the door.

## Licence

MIT. Because breaking your users' CI pipelines to spite one AI vendor is a terrible trade.
