#!/bin/bash
set -e

if command -v claude >/dev/null 2>&1; then
    echo "Claude Code is already installed: $(command -v claude)"
    exit 0
fi

echo "Installing Claude Code..."
# Anthropic's signed apt repo, stable channel
CLAUDE_KEY=$(mktemp)
trap 'rm -f "$CLAUDE_KEY"' EXIT
curl -fsSL https://downloads.claude.ai/keys/claude-code.asc -o "$CLAUDE_KEY"
echo "bd70a5e4a268002704024ceba7f8446024114e94f3f0bdd11c23a9e592be81c6  $CLAUDE_KEY" | sha256sum -c - >/dev/null
sudo install -d -m 0755 /etc/apt/keyrings
sudo install -m 0644 "$CLAUDE_KEY" /etc/apt/keyrings/claude-code.asc
echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/stable stable main" | sudo tee /etc/apt/sources.list.d/claude-code.list >/dev/null
sudo apt-get update
sudo apt-get install -y claude-code

echo ""
echo "Claude Code installed. Run 'claude' to get started."
echo "Update it with: sudo apt update && sudo apt upgrade claude-code"
