#!/bin/bash
#
# check-approval-gate.sh — verify that factory files which can lead to a factory
# change carry the approval gate (GR-APPROVAL-001). Read-only.
#
# Rule: every "Self-improvement" section in a skill, reference, or agent must
#   (a) contain approval wording ("explicit approval" or "Apply these changes?"), or
#   (b) be a short pointer (at most 20 lines) to the shared standard
#       (self-improvement/references/standard.md), which owns the gate, or
#   (c) describe no action at all (no apply / modify / update / change wording),
#       such as a lifecycle-stage description.
# The standard itself must contain the approval question.
#
# Usage: check-approval-gate.sh [<repo-root>]     (default: current directory)
# Exit:  0 = all pass, 1 = at least one failure.

set -euo pipefail

ROOT="${1:-.}"
cd "$ROOT"

STANDARD="skills/self-improvement/references/standard.md"
FAILS=0
CHECKED=0

if [ ! -f "$STANDARD" ] || ! grep -q "Apply these changes?" "$STANDARD"; then
    echo "FAIL $STANDARD: missing the approval question \"Apply these changes?\"" >&2
    FAILS=$((FAILS + 1))
fi

while IFS= read -r FILE; do
    # One line per self-improvement section:
    # <heading line no>|<line count>|<approval 0/1>|<pointer 0/1>|<acts 0/1>
    RESULTS=$(awk '
        function flush() {
            if (inside) print start "|" count "|" gate "|" ptr "|" acts
            inside = 0
        }
        {
            if (match($0, /^#+ /)) {
                level = RLENGTH - 1
                if (inside && level <= curlevel) flush()
                if (tolower($0) ~ /self[- ]improvement/ && level >= 2 && level <= 3) {
                    inside = 1; curlevel = level; start = NR; count = 0; gate = 0; ptr = 0; acts = 0
                    next
                }
            }
            if (inside) {
                count++
                if (tolower($0) ~ /explicit (user )?approval|apply these changes\?/) gate = 1
                if ($0 ~ /self-improvement\/references\/standard\.md/) ptr = 1
                if (tolower($0) ~ /appl(y|ied)|modif|updat|chang/) acts = 1
            }
        }
        END { flush() }
    ' "$FILE")
    [ -n "$RESULTS" ] || continue
    while IFS='|' read -r LINE COUNT GATE PTR ACTS; do
        CHECKED=$((CHECKED + 1))
        if [ "$GATE" = "1" ]; then continue; fi
        if [ "$PTR" = "1" ] && [ "$COUNT" -le 20 ]; then continue; fi
        if [ "$ACTS" = "0" ]; then continue; fi
        echo "FAIL $FILE:$LINE: self-improvement section has no approval wording and is not a short pointer to the standard" >&2
        FAILS=$((FAILS + 1))
    done <<< "$RESULTS"
done < <(find skills agents -name '*.md' ! -path '*/supabase*' ! -path "$STANDARD" | sort)

echo "Checked $CHECKED self-improvement sections; $FAILS failure(s)." >&2
[ "$FAILS" -eq 0 ]
