#!/usr/bin/env bash
set -euo pipefail

installer="$(cd "$(dirname "$0")/.." && pwd)/blist-init-repo.sh"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT
mkdir "$sandbox/bin" "$sandbox/repo"

cat > "$sandbox/bin/curl" <<'MOCK'
#!/usr/bin/env bash
if [[ "$2" == */slsa.yml ]]; then
  printf 'partial download\n' > "$4"
  exit 22
fi
printf 'fixture for %s\n' "$2" > "$4"
MOCK
cat > "$sandbox/bin/gh" <<'MOCK'
#!/usr/bin/env bash
cat >/dev/null
MOCK
chmod +x "$sandbox/bin/"*
export PATH="$sandbox/bin:$PATH"

cd "$sandbox/repo"
git init -q
git config user.name 'Installer test'
git config user.email 'installer@example.invalid'
printf 'unrelated\n' > unrelated.txt
git add unrelated.txt
mkdir -p .github/workflows
printf 'existing workflow\n' > .github/workflows/slsa.yml

bash "$installer" .
git cat-file -e HEAD:Makefile
git cat-file -e HEAD:.gitignore
git cat-file -e HEAD:.github/dependabot.yml
[[ "$(git diff --cached --name-only)" == unrelated.txt ]]
[[ "$(cat .github/workflows/slsa.yml)" == 'existing workflow' ]]
[[ -z "$(git ls-tree --name-only HEAD -- .github/workflows/slsa.yml)" ]]

before="$(git rev-parse HEAD)"
bash "$installer" .
[[ "$(git rev-parse HEAD)" == "$before" ]]
printf 'Installer regression passed\n'
