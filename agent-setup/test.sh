#!/usr/bin/env bash
set -euo pipefail
setup="$(cd "$(dirname "$0")/.." && pwd)/bin/setup-agents"
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
export HOME="$temp/home" EFS_MOUNT_POINT="$temp/efs"
source_dir="$HOME/agent-config"
config="$HOME/.codex/config.toml"
mkdir -p "$source_dir"/{skills/example,codex} "$HOME/.codex" "$EFS_MOUNT_POINT" \
  "$HOME/.local/share/cursor-plugins/pstack/skills/installed"
touch "$source_dir/skills/example/SKILL.md" "$HOME/.local/share/cursor-plugins/pstack/skills/installed/SKILL.md"
echo 'Instructions' > "$source_dir/MY_AGENTS.md"
cat > "$source_dir/codex/config.template.toml" <<'TOML'
model = "example"
[features]
hooks = true
[[skills.config]]
path = "managed"
enabled = true
TOML
cat > "$config" <<'TOML'
[otel]
environment = "local"
[features]
local = true
[hooks.state."example"]
trusted_hash = "dummy"
[[skills.config]]
path = "user"
enabled = false
TOML

"$setup"
cmp "$HOME/.codex/AGENTS.md" "$source_dir/MY_AGENTS.md"
[[ -L "$HOME/.agents/skills/example" && -L "$HOME/.agents/skills/installed" ]]
[[ ! -L "$HOME/.codex/auth.json" && ! -L "$HOME/docs" && ! -e "$EFS_MOUNT_POINT/docs" ]]
for item in 'model = "example"' 'environment = "local"' 'local = true' 'hooks = true' 'trusted_hash = "dummy"' 'path = "user"' 'path = "managed"'; do
  grep -Fq "$item" "$config"
done
cp "$config" "$temp/merged"
mountpoint() { [[ $2 == "$EFS_MOUNT_POINT" ]]; }
stat() { if [[ $4 == "$EFS_MOUNT_POINT" ]]; then echo nfs; else command stat "$@"; fi; }
export -f mountpoint stat
"$setup"
"$setup"
cmp "$config" "$temp/merged"
[[ $(readlink "$HOME/.codex/auth.json") == "$EFS_MOUNT_POINT/.codex/auth.json" ]]
[[ "$HOME/docs" -ef "$EFS_MOUNT_POINT/docs" && "$HOME/plans" -ef "$EFS_MOUNT_POINT/docs/plans" ]]
unlink "$HOME/.codex/auth.json"
unlink "$HOME/docs"
mkdir "$HOME/docs"
echo dummy > "$HOME/.codex/auth.json"
"$setup"
[[ ! -L "$HOME/.codex/auth.json" && ! -L "$HOME/docs" ]]
echo 'Agent setup tests passed'
