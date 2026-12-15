#!/usr/bin/env bash
# selftest-validate.sh — proves validate-structure.mjs is not vacuous: plants defects in a scratch copy, expects exit 1.
# Usage: bash evals/selftest-validate.sh   (exit 0 = clean tree passes and every planted defect is caught)
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=$PWD; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fresh() { rm -rf "$T/c"; mkdir "$T/c"; git ls-files -z | (cd "$SRC" && xargs -0 -I{} cp --parents {} "$T/c" 2>/dev/null || true); }
run() { (cd "$T/c" && node evals/validate-structure.mjs); }
fresh; run >/dev/null || { echo "FAIL: clean copy does not pass"; exit 1; }
# 1. unlinked bundled file (check A)
fresh; echo "# stray" > "$T/c/skills/planning/stray.md"
out=$(run) && { echo "FAIL: unlinked file not caught"; exit 1; }; grep -q 'stray.md is not linked' <<<"$out"
# 2. missing anchor (check E)
fresh; sed -i 's/^## Test Coverage/## Renamed Away/' "$T/c/skills/planning/SKILL.md" "$T/c/references/dispatch-templates.md" 2>/dev/null || true
echo "references/dispatch-templates.md	No Such Heading Xyz" >> "$T/c/evals/anchors.tsv"
out=$(run) && { echo "FAIL: missing anchor not caught"; exit 1; }; grep -q 'No Such Heading Xyz' <<<"$out"
# 3. bad Skill() reference (check C)
fresh; echo 'Skill(code-foundations:nonexistent-skill)' >> "$T/c/commands/build.md"
out=$(run) && { echo "FAIL: broken Skill ref not caught"; exit 1; }; grep -q 'nonexistent-skill' <<<"$out"
# 4. dangling backticked repo path (check B)
fresh; echo 'See `references/no-such-file.md`.' >> "$T/c/commands/build.md"
out=$(run) && { echo "FAIL: dangling path not caught"; exit 1; }; grep -q "no-such-file.md" <<<"$out"
echo "OK — clean tree passes; 4 planted defects reported with non-zero exit"
