#!/usr/bin/env bash
# The checks CI runs on every pull request. Run it yourself before pushing: bash scripts/check.sh
# A check that fails exits with a non-zero code, which turns the GitHub check red and blocks the merge.
set -euo pipefail
fail=0
err() { echo "::error::$1"; fail=1; }

page=site/index.html
[ -f "$page" ] || err "$page is missing"

# 1. Basic HTML rules (the same kind of rules the SEO report checks).
grep -q '<title>[^<]\{5,60\}</title>' "$page" || err "title missing or not 5-60 characters"
grep -q '<meta name="description"' "$page"   || err "meta description missing"
[ "$(grep -c '<h1' "$page")" -eq 1 ]          || err "page must have exactly one <h1>"
grep -q '__BUILD_SHA__' "$page"               || err "build placeholder __BUILD_SHA__ missing (deploy needs it)"

# 2. Every <img> has an alt attribute.
if grep -o '<img[^>]*>' "$page" | grep -vq 'alt='; then err "an <img> has no alt attribute"; fi

# 3. No secrets or leftovers.
if grep -rInE '(api[_-]?key|password|secret)\s*[:=]' site/; then err "looks like a secret in site/"; fi
if grep -rIn 'TODO' site/; then err "remove TODO before merging"; fi

[ "$fail" -eq 0 ] && echo "All checks passed." || exit 1
