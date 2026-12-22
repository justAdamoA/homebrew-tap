# homebrew-tap

Official Homebrew tap for [AgentStatus](https://agentstatus.app) — always-on-top macOS status lights for AI coding agents.

## Install

```bash
brew install justadamoa/tap/agent-status
```

Then wire up hooks for your detected coding agents and launch the app:

```bash
"$(brew --prefix agent-status)/share/agent-status/setup-hooks.sh"
open "$(brew --prefix agent-status)/AgentStatus.app"
```

## Upgrade & Uninstall

```bash
brew upgrade agent-status

# Uninstall (remove hooks first if desired)
"$(brew --prefix agent-status)/share/agent-status/setup-hooks.sh" --remove
brew uninstall agent-status
```

See the full [Installation Guide](https://github.com/justadamoa/agent-status/blob/main/docs/INSTALL.md) for all options and macOS Automation permissions.
