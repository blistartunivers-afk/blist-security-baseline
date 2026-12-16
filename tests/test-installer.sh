#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/target/.github"
cat > "$tmp/bin/curl" <<'MOCK'
#!/usr/bin/env bash
printf 'downloaded %s\n' "$2" > "$4"
MOCK
cat > "$tmp/bin/gh" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == api && "$2" == repos/acme/private-project ]]; then
  printf 'trunk\n'
  exit 0
fi
if [[ "$1" == api && "$2" == --method ]]; then
  printf '%s\n' "$4" >> "$GH_CALL_LOG"
  cat >/dev/null
  exit 0
fi
exit 2
MOCK
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH"
export GH_CALL_LOG="$tmp/gh-calls"
cd "$tmp/target"
git init -q -b trunk
git config user.name Test
git config user.email test@example.invalid
git remote add origin https://github.com/acme/private-project.git
printf 'project\n' > README.md
printf 'custom owners\n' > CODEOWNERS
printf 'custom security\n' > SECURITY.md
git add README.md CODEOWNERS SECURITY.md
git commit -qm initial
bash "$root/blist-init-repo.sh" . >/dev/null
git cat-file -e HEAD:Makefile
test "$(git show HEAD:CODEOWNERS)" = 'custom owners'
test "$(git show HEAD:SECURITY.md)" = 'custom security'
grep -q '/branches/trunk/protection' "$GH_CALL_LOG"
first="$(git rev-parse HEAD)"
bash "$root/blist-init-repo.sh" . >/dev/null
test "$(git rev-parse HEAD)" = "$first"
printf 'installer regression passed\n'
