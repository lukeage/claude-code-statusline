# claude-statusline

A custom statusline for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) on Windows (PowerShell 7+).

![statusline](https://img.shields.io/badge/platform-Windows-blue)

## What it shows

```
claude-sonnet-4-6 | my-project • main | 5h 42% (1h 23m) • 7d 68% (2d 5h) | ctx 31% (62k/200k)
```

- **Model** — current Claude model in orange
- **Folder** — working directory name in cyan
- **Git branch** — current branch (or short SHA for detached HEAD) in purple
- **Usage** — 5-hour and 7-day rate limit utilization with time until reset
- **Context window** — percentage used with token counts

## Prerequisites

- Windows 10/11
- [PowerShell 7+](https://github.com/PowerShell/PowerShell) (`pwsh`)
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) CLI
- Git (for branch display)

## Install

1. **Copy the scripts** to `~/.claude/`:

```powershell
Copy-Item statusline-command.ps1 ~/.claude/
Copy-Item fetch-usage.ps1 ~/.claude/
Copy-Item fetch-usage-bg.ps1 ~/.claude/
```

2. **Add the statusline config** to `~/.claude/settings.json`:

```jsonc
{
  "statusLine": {
    "type": "command",
    "command": "pwsh -NoProfile -NonInteractive -File ~/.claude/statusline-command.ps1"
  }
}
```

3. **(Optional) Add hooks** to keep usage data fresh. Add to `settings.json`:

```jsonc
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "pwsh -NoProfile -NonInteractive -File ~/.claude/fetch-usage-bg.ps1"
          }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "pwsh -NoProfile -NonInteractive -File ~/.claude/fetch-usage-bg.ps1"
          }
        ]
      }
    ]
  }
}
```

This fetches usage data in the background before each tool use and when Claude stops, so the statusline stays up to date without blocking.

## How it works

### Statusline (`statusline-command.ps1`)

Claude Code pipes JSON to the statusline command via stdin on each render. The script parses the JSON for model name, working directory, and context window data. It fetches the git branch from the working directory and reads cached usage data from a temp file.

### Usage fetching (`fetch-usage.ps1` / `fetch-usage-bg.ps1`)

`fetch-usage.ps1` reads the OAuth token from `~/.claude/.credentials.json` and calls the Anthropic usage API. Results are cached to `$env:TEMP/.claude_usage_cache`.

`fetch-usage-bg.ps1` is a thin wrapper that spawns `fetch-usage.ps1` as a hidden background process, so it never blocks the statusline or hooks.

## Customization

Edit `statusline-command.ps1` to change colors, separators, or which sections are shown. The ANSI color definitions are at the top of the build section — swap in any SGR codes or 256-color/truecolor values you like.
