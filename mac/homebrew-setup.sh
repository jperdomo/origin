#!/bin/sh
set -e
BREW_INSTALLER=$(mktemp)
trap 'rm -f "$BREW_INSTALLER"' EXIT
# Pin the commit, not HEAD: update BREW_COMMIT and the checksum together
BREW_COMMIT=d17e74230425aaad45f4c5da9c7d563744cb9b80
curl -fsSL "https://raw.githubusercontent.com/Homebrew/install/$BREW_COMMIT/install.sh" -o "$BREW_INSTALLER"
echo "1a3e980f037257256f665a6dd3a67091d6f760e62459ea73c1bbd2e454c6530b  $BREW_INSTALLER" | sha256sum -c - >/dev/null
/bin/bash "$BREW_INSTALLER"

# Put brew on PATH in new terminals
for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$b" ]; then
        LINE="eval \"\$($b shellenv)\""
        grep -qsF "$LINE" "$HOME/.zprofile" || printf '\n%s\n' "$LINE" >> "$HOME/.zprofile"
        break
    fi
done
