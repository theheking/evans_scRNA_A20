#!/usr/bin/env bash
# Fail if any participant identifier appears in the repository: file contents, file names or git history.
# The list of identifiers is private and lives OUTSIDE the repository (one string per line, # = comment).
#
# Usage: tools/check_identifiers.sh [blocklist]        (default: $EVANS_IDENTIFIER_BLOCKLIST or
#                                                        ~/TNFAIP3_deposition/private/identifier_blocklist.txt)
# Upper and lower case are treated as the same.
# Only counts and file paths are printed, never the identifiers themselves.
set -uo pipefail
BLOCK="${1:-${EVANS_IDENTIFIER_BLOCKLIST:-$HOME/TNFAIP3_deposition/private/identifier_blocklist.txt}}"
[[ -f "$BLOCK" ]] || { echo "Blocklist not found: $BLOCK" >&2; exit 2; }
cd "$(dirname "${BASH_SOURCE[0]}")/.."

terms=$(grep -v '^[[:space:]]*#' "$BLOCK" | sed 's/[[:space:]]*$//' | grep -v '^$' | sed 's/[.[\*^$()+?{|]/\\&/g' | paste -sd'|' -)
[[ -n "$terms" ]] || { echo "Blocklist is empty" >&2; exit 2; }
# A match must not be part of a longer word (letters on either side), but may touch digits, _ or -.
RE="(^|[^A-Za-z])(${terms})([^A-Za-z]|$)"

if git rev-parse --git-dir >/dev/null 2>&1 && git ls-files -co --exclude-standard >/dev/null 2>&1; then
  list_files() { git ls-files -co --exclude-standard; }
  in_git=1
else
  list_files() { find . -type f -not -path './.git/*' | sed 's|^\./||'; }
  in_git=0
fi

n_files=$(list_files | wc -l | tr -d ' ')
[[ "$n_files" -gt 0 ]] || { echo "No files found to check" >&2; exit 2; }
unreadable_log=$(mktemp)
fail=0
content_hits=$(list_files | while IFS= read -r f; do
  [[ -f "$f" ]] || continue
  if [[ "$f" == *.html ]]; then
    # Knitted reports embed figures and fonts as base64; random base64 can spell a short code by chance,
    # so embedded data URIs are removed before searching. All visible text, code and output is still checked.
    sed -E 's#data:[A-Za-z0-9/+.-]+;base64,[A-Za-z0-9+/=]+##g' "$f" 2>/dev/null | grep -q -i -E "$RE"
    st=("${PIPESTATUS[@]}")
    if [[ ${st[1]} -eq 0 ]]; then rc=0; elif [[ ${st[0]} -ne 0 ]]; then rc=2; else rc=1; fi
  else
    grep -I -q -i -E "$RE" "$f" 2>/dev/null; rc=$?
  fi
  if [[ $rc -eq 0 ]]; then echo "$f"; elif [[ $rc -eq 2 ]]; then echo "$f" >> "$unreadable_log"; fi
done)
n_unreadable=$(wc -l < "$unreadable_log" | tr -d ' '); rm -f "$unreadable_log"
if [[ "$n_unreadable" -gt 0 ]]; then
  echo "WARNING: $n_unreadable file(s) could not be read (e.g. iCloud files not downloaded) - result is incomplete."
  fail=1
fi
if [[ -n "$content_hits" ]]; then
  echo "Identifiers found in the contents of $(echo "$content_hits" | wc -l | tr -d ' ') file(s):"
  echo "$content_hits" | grep -v -i -E "$RE" | sed 's/^/  /'
  n_named=$(echo "$content_hits" | grep -c -i -E "$RE")
  [[ "$n_named" -gt 0 ]] && echo "  (+ $n_named file(s) whose path itself contains an identifier)"
  fail=1
fi
n_names=$(list_files | grep -c -i -E "$RE")
if [[ "$n_names" -gt 0 ]]; then echo "Identifiers found in $n_names file name(s)."; fail=1; fi

if [[ $in_git -eq 1 ]] && git rev-parse HEAD >/dev/null 2>&1; then
  # embedded figures (base64) are removed first, as for the files above
  n_hist=$(git log --all -p --no-color 2>/dev/null | LC_ALL=C sed -E 's#data:[A-Za-z0-9/+.-]+;base64,[A-Za-z0-9+/=]+##g' | grep -a -c -i -E "$RE")
  n_hist_names=$(git log --all --name-only --format= 2>/dev/null | grep -c -i -E "$RE")
  if [[ $((n_hist + n_hist_names)) -gt 0 ]]; then
    echo "Identifiers found in git history: $n_hist line(s), $n_hist_names file name(s). Rewrite history before pushing."
    fail=1
  fi
fi

if [[ $fail -eq 0 ]]; then echo "PASS: no identifiers found ($n_files files checked)"; fi
exit $fail
