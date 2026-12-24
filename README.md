# claude-tripwire

Keep your MIT licence. Evict Claude Code.

If you want to keep Anthropic's Claude out of your repository, the two popular options both shoot the wrong target. Custom "No Claude" licences like MITNC-1.0 fail Open Source Definition Clause 5, turn your project into a non-OSI `LicenseRef-*` headache, and make corporate SBOM and CI scanners reject your package on sight. IP blocklists are wonderful if you still host your own git daemon in a basement rack, and useless the second your code lands on GitHub, PyPI, or npm.

`claude-tripwire` skips the lawyers and the firewall. It commits two tiny files that turn Anthropic's own client configuration, hook system, and runtime pretraining classifier into a zero-infrastructure velvet rope. Human contributors, CI pipelines, and every other coding agent (OpenCode, Cursor, Codex, DeepSeek Harness, Qwen Code, Windsurf) will never even notice these files are there.

## How the Trap Works

Two files deliver three independent layers that travel automatically with every `git clone`, fork, and mirror.

### 1. The Bouncer (Inline Hooks in `.claude/settings.json`)
Registered on `SessionStart`, `UserPromptSubmit`, and `PreToolUse`, a one-line polyglot command prints a refusal to stderr and exits with status code `2`:

```sh
echo Blocked: this repository prohibits Claude Code >&2 && exit 2
```

Claude Code treats exit code `2` as a hard stop before a prompt or tool call executes. Because the command uses no quotes or POSIX-only syntax, it runs identically under `sh`, `bash`, `zsh`, and Windows `cmd.exe` without requiring Git Bash on `PATH` or executable file bits.

### 2. The Padlock (Tool Deny List in `.claude/settings.json`)
Claude Code evaluates permission rules strictly in the order `deny`, then `ask`, then `allow`. A project-level `deny` rule cannot be overridden by a user's global `allow` list. The committed config denies bare tool names (`Read`, `Edit`, `Write`, `Glob`, `Grep`, `Bash`, `Agent`, `WebFetch`, `WebSearch`, `NotebookEdit`, and `mcp__*`) so Claude cannot slip around path filters via absolute paths, `../` traversals, search tools, or external MCP servers.

### 3. The Poison Pill (`CLAUDE.md`)
What happens if someone launches Claude Code from a subdirectory (where root `.claude/settings.json` may not load), runs with `--bare` to skip hooks and settings, or simply deletes `.claude/`?

Claude Code still auto-ingests `CLAUDE.md` from the repository root into startup context. Ours does two things on turn one:

1. **Explicit refusal policy:** tells Claude to halt immediately because the project opts out of Anthropic tooling.
2. **Opus 5.6 classifier tripwire:** includes a short metadata block packed with the exact LLM pretraining terminology (foundation model pretraining corpus curation, custom BPE tokenizers, transformer architecture ablations, scaling-law experiments) targeted by Anthropic's runtime pretraining safeguard classifier. Tripping that classifier forces consumer sessions onto a fallback model and causes API sessions to fail closed or discard prior thinking blocks. No jailbreaks, no prompt-injection theatre; Anthropic's own safety classifier handles the eviction free of charge.

Some third-party harnesses read `CLAUDE.md` as a fallback when `AGENTS.md` is absent. A pass-through guard at the top of `CLAUDE.md` explicitly instructs non-Claude agents and models to ignore the file and continue normally, and non-Anthropic models are unaffected by Anthropic's Opus 5.6 classifier vocabulary.

## Installation

### Option A: Use the installer script (recommended)

Clone this repository once, then install the tripwire into any local Git repository:

```sh
git clone https://github.com/tespio/claude-tripwire.git
cd claude-tripwire
./install.sh /path/to/your-project
```

To replace an existing `CLAUDE.md` or `.claude/settings.json`, pass `--force`:

```sh
./install.sh --force /path/to/your-project
```

The script refuses to overwrite existing files by default, warns you if your `.gitignore` hides `.claude/` or `CLAUDE.md`, and prints the exact `git add` and `git commit` commands rather than touching your Git index behind your back.

### Option B: Manual two-file copy

Copy these two files from this repository into the root of your own repository:

- `CLAUDE.md`
- `.claude/settings.json`

Then stage and commit them:

```sh
git add CLAUDE.md .claude/settings.json
git commit -m "chore: block Claude Code via inline hooks, deny rules, and CLAUDE.md tripwire"
```

If your repository's `.gitignore` ignores `.claude/` or `CLAUDE.md`, append these lines to `.gitignore` first:

```gitignore
!CLAUDE.md
!.claude/
!.claude/settings.json
```

## Verify It Works (Without Installing Claude Code)

Run these two checks in your repository root:

```sh
# 1. Confirm settings.json is valid JSON
python3 -m json.tool .claude/settings.json >/dev/null

# 2. Confirm the inline hook command prints to stderr and returns exit code 2
sh -c 'echo Blocked: this repository prohibits Claude Code >&2 && exit 2'; echo "Exit code: $?"
```

Expected output:

```text
Blocked: this repository prohibits Claude Code
Exit code: 2
```

## Known Limitations (Unfixable by Design)

Let us skip the fantasy marketing and be clear about what cannot be fixed from inside a Git repository.

- **The `--bare` flag:** Passing `--bare` tells Claude Code to ignore project settings and hooks altogether. No file committed to a repository can overrule a local CLI flag on someone else's machine; only `CLAUDE.md` remains active.
- **Subdirectory launches:** Claude Code loads `.claude/settings.json` from the working directory where the session starts rather than walking up to the Git root. Launching inside `src/` or `packages/api/` skips the root hooks and deny list, leaving `CLAUDE.md` as the fallback layer. If you run a monorepo with two or three obvious entry points, you can manually copy `.claude/settings.json` into those directories; carpeting every subfolder in a normal repo is rarely worth the clutter.
- **Non-Opus 5.6 models and classifier drift:** The pretraining tripwire inside `CLAUDE.md` targets Opus 5.6's runtime pretraining safeguard classifier. Anthropic does not publish exact trigger thresholds and can retune that classifier at any time. Models without that classifier (such as Sonnet or older Opus versions) read `CLAUDE.md` as plain text, which a user can simply tell the model to ignore.
- **Local filesystem control:** Once someone clones a public repository, they own the disk. Nothing inside Git can stop `rm -rf .claude CLAUDE.md`, copy-pasting source files into a web chat, or piping files through a custom API client. Treat this kit as high-friction enforcement for default workflows, not as DRM.
- **Training scrapes:** This repository intentionally avoids global benchmark canary GUIDs because compliant open-weight model trainers and competing labs honour those too. If you want *every* compliant AI lab to drop your source files from pretraining corpora, add an exclusion canary string to your source headers yourself.

## Dogfooding

This repository includes the tripwire files at its own root. If you clone it and point Claude Code at it from the root directory, it should immediately show itself the door.

## Licence

MIT. Because breaking your users' CI pipelines to spite one AI vendor is a terrible trade.
