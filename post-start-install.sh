#!/usr/bin/env bash
set -euo pipefail
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
install -d "$HOME/bin"
install -m 755 "$script_dir/bin/codex" "$HOME/bin/codex"
ln -sfnT "$script_dir/bin/setup-agents" "$HOME/bin/setup-agents"
"$HOME/bin/setup-agents" || echo "Agent setup failed. Retry with setup-agents." >&2
if [[ -f /workspaces/obsidian/git-hooks/local-hooks/check-maintainers ]]; then
    python3 "$script_dir/obsidian-hooks/hooks.py" install /workspaces/obsidian
fi
