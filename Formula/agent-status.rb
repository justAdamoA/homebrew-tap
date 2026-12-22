class AgentStatus < Formula
  desc "Always-on-top macOS status lights for AI coding agents"
  homepage "https://agentstatus.app"
  url "https://github.com/justadamoa/agent-status/archive/refs/tags/v0.5.0.tar.gz"
  sha256 "2d79be98be764eb71d4dcfd39b91d820322a7a1e8250d6b71c9262827328cc8d"
  license "MIT"
  head "https://github.com/justadamoa/agent-status.git", branch: "main"

  depends_on macos: :sonoma

  def install
    inreplace "scripts/build-app.sh", "/tmp/agent-status-swift-cache", (buildpath/".swift-cache").to_s

    ENV["AGENT_STATUS_VERSION"] = version.to_s
    ENV["AGENT_STATUS_BUILD"] = "1"

    system "./scripts/build-app.sh"

    bin.install "dist/agent-status"
    prefix.install "dist/AgentStatus.app"
    pkgshare.install "hooks", "scripts"

    (pkgshare/"setup-hooks.sh").write <<~SH
      #!/usr/bin/env bash
      set -euo pipefail

      CLI="#{opt_bin}/agent-status"
      SHARE="#{opt_pkgshare}"
      REMOVE_MODE="no"
      INSTALL_AGY="auto"
      INSTALL_CODEX="auto"
      INSTALL_PI="auto"
      INSTALL_OPENCODE="auto"
      INSTALL_CLAUDE="auto"
      EXPLICIT_HOOK_FLAG="no"
      REMOVE_ARGS=()

      set_explicit_hook_mode() {
        if [[ "$EXPLICIT_HOOK_FLAG" == "no" ]]; then
          EXPLICIT_HOOK_FLAG="yes"
          INSTALL_AGY="no"
          INSTALL_CODEX="no"
          INSTALL_PI="no"
          INSTALL_OPENCODE="no"
          INSTALL_CLAUDE="no"
        fi
      }

      while [[ $# -gt 0 ]]; do
        case "$1" in
          --remove)    REMOVE_MODE="yes"; shift ;;
          --agy)       set_explicit_hook_mode; INSTALL_AGY="yes"; REMOVE_ARGS+=("--agy"); shift ;;
          --codex)     set_explicit_hook_mode; INSTALL_CODEX="yes"; REMOVE_ARGS+=("--codex"); shift ;;
          --pi)        set_explicit_hook_mode; INSTALL_PI="yes"; REMOVE_ARGS+=("--pi"); shift ;;
          --opencode)  set_explicit_hook_mode; INSTALL_OPENCODE="yes"; REMOVE_ARGS+=("--opencode"); shift ;;
          --claude)    set_explicit_hook_mode; INSTALL_CLAUDE="yes"; REMOVE_ARGS+=("--claude"); shift ;;
          --all-hooks) EXPLICIT_HOOK_FLAG="yes"; INSTALL_AGY="yes"; INSTALL_CODEX="yes"; INSTALL_PI="yes"; INSTALL_OPENCODE="yes"; INSTALL_CLAUDE="yes"; shift ;;
          -h|--help)
            echo "Usage: $(basename "$0") [--remove] [--agy] [--codex] [--pi] [--opencode] [--claude] [--all-hooks]"
            exit 0
            ;;
          *)
            echo "Unknown option: $1" >&2
            exit 2
            ;;
        esac
      done

      if [[ "$REMOVE_MODE" == "yes" ]]; then
        if [[ ${#REMOVE_ARGS[@]} -eq 0 ]]; then
          exec "$SHARE/scripts/uninstall.sh" --hooks-only
        else
          exec "$SHARE/scripts/uninstall.sh" "${REMOVE_ARGS[@]}"
        fi
      fi

      INSTALLED=()
      if [[ "$INSTALL_AGY" == "yes" || ( "$INSTALL_AGY" == "auto" && -d "$HOME/.gemini" ) ]]; then
        python3 "$SHARE/hooks/install-agy-hooks.py" "$CLI"
        INSTALLED+=("agy")
      fi

      CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
      if [[ "$INSTALL_CODEX" == "yes" || ( "$INSTALL_CODEX" == "auto" && -d "$CODEX_DIR" ) ]]; then
        python3 "$SHARE/hooks/install-codex-hooks.py" "$CLI"
        INSTALLED+=("codex")
      fi

      PI_EXT_DIR="$HOME/.pi/agent/extensions"
      if [[ "$INSTALL_PI" == "yes" || ( "$INSTALL_PI" == "auto" && -d "$HOME/.pi" ) ]]; then
        mkdir -p "$PI_EXT_DIR"
        cp "$SHARE/hooks/pi/agent-status.ts" "$PI_EXT_DIR/agent-status.ts"
        echo "Installed Pi extension into $PI_EXT_DIR/agent-status.ts"
        INSTALLED+=("pi")
      fi

      OPENCODE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
      if [[ "$INSTALL_OPENCODE" == "yes" || ( "$INSTALL_OPENCODE" == "auto" && -d "$OPENCODE_DIR" ) ]]; then
        AGENT_STATUS_CLI="$CLI" "$SHARE/scripts/install-opencode-plugin.sh"
        INSTALLED+=("opencode")
      fi

      CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
      if [[ "$INSTALL_CLAUDE" == "yes" ]]; then
        python3 "$SHARE/hooks/install-claude-hooks.py" "$CLI"
        INSTALLED+=("claude")
      elif [[ "$INSTALL_CLAUDE" == "auto" && -d "$CLAUDE_DIR" ]]; then
        if python3 "$SHARE/hooks/install-claude-hooks.py" "$CLI"; then
          INSTALLED+=("claude")
        else
          echo "Warning: Claude Code hooks skipped (settings.json left untouched)." >&2
        fi
      fi

      if [[ ${#INSTALLED[@]} -eq 0 ]]; then
        echo "No supported agents detected. Pass --agy, --codex, --pi, --opencode, --claude, or --all-hooks."
      else
        echo "Wired AgentStatus hooks for: ${INSTALLED[*]}"
      fi
    SH
    chmod 0755, pkgshare/"setup-hooks.sh"
  end

  def caveats
    <<~EOS
      To wire up hooks for detected coding agents (Claude Code, Codex, Antigravity, OpenCode, Pi):
        #{opt_pkgshare}/setup-hooks.sh

      To remove hooks later:
        #{opt_pkgshare}/setup-hooks.sh --remove

      To launch AgentStatus.app (and optionally link it into ~/Applications):
        mkdir -p ~/Applications
        ln -sf #{opt_prefix}/AgentStatus.app ~/Applications/AgentStatus.app
        open #{opt_prefix}/AgentStatus.app

      For exact iTerm2 tab/pane focus, allow AgentStatus -> iTerm2 in:
        System Settings -> Privacy & Security -> Automation
    EOS
  end

  test do
    assert_match "agent-status v#{version}", shell_output("#{bin}/agent-status version")
    assert_equal "{}\n", pipe_output("#{bin}/agent-status hook claude", "{}")
    assert_predicate prefix/"AgentStatus.app/Contents/MacOS/AgentStatus", :executable?
  end
end
