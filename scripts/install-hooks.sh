#!/usr/bin/env bash
# Installs a git pre-push hook that runs the same checks as CI: stylua --check, selene and rojo build.
# Run once per clone: the hook is shared by all worktrees of that clone.
set -euo pipefail

hooks_dir="$(git rev-parse --git-common-dir)/hooks"
mkdir -p "$hooks_dir"

cat > "$hooks_dir/pre-push" <<'HOOK'
#!/usr/bin/env bash
# Installed by scripts/install-hooks.sh. Skip once with: git push --no-verify
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
export PATH="$HOME/.rokit/bin:$PATH"

for tool in stylua selene rojo; do
	if ! command -v "$tool" >/dev/null 2>&1; then
		echo "pre-push: '$tool' not found. Run 'rokit install' first." >&2
		exit 1
	fi
done

echo "pre-push: stylua --check"
stylua --check src/ studio/ tests/
echo "pre-push: selene"
selene src/
echo "pre-push: rojo build"
out="$(mktemp -t museum-prepush.XXXXXX)"
trap 'rm -f "$out"' EXIT
rojo build studio.project.json -o "$out.rbxlx"
rm -f "$out.rbxlx"
echo "pre-push: ok"
HOOK

chmod +x "$hooks_dir/pre-push"
echo "Installed $hooks_dir/pre-push"
