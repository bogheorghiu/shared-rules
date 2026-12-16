#!/bin/bash
# Checks the rule atoms' shape. The redesign brief makes these absolutes, and an
# absolute held only in prose bends (red-lines-are-gates.md), so they are checked here:
#   - each atom opens with its why, then its how: the reason is the rule;
#   - why + how stay short (MAX_WORDS), so an atom is likely to be read and applied;
#   - only Why, How, Lineage and "Composes with" sections, so edge-case lists can't regrow;
#   - every atom names at least one other atom, every name resolves, and every atom is
#     named by another: atoms compose into a structure, not a list;
#   - the folder's README names every atom, so the map can't drift from the files.
# Usage: bash tests/atoms.test.sh [folder]   (default: docs/redesign/atoms)
cd "$(dirname "$0")/.." || exit 1
dir=${1:-docs/redesign/atoms}
MAX_WORDS=180
fail=0
bad() { echo "FAIL - $1"; fail=1; this=1; }

atoms=$(cd "$dir" && ls *.md | grep -v '^README\.md$')
[ -n "$atoms" ] || { echo "FAIL - no atoms in $dir"; exit 1; }
[ -f "$dir/README.md" ] || bad "no README.md in $dir"

for a in $atoms; do
    f="$dir/$a"; this=0
    head -1 "$f" | grep -q '^# ' || bad "$a: first line is not a '# ' title"
    first=$(sed '1d' "$f" | grep -v '^[[:space:]]*$' | head -1)
    case "$first" in '**Why.**'*) ;; *) bad "$a: does not open with **Why.**" ;; esac
    why_line=$(grep -n '^\*\*Why\.\*\*' "$f" | head -1 | cut -d: -f1)
    how_line=$(grep -n '^\*\*How\.\*\*' "$f" | head -1 | cut -d: -f1)
    if [ -z "$how_line" ]; then bad "$a: no **How.** section"
    elif [ -n "$why_line" ] && [ "$how_line" -lt "$why_line" ]; then bad "$a: How comes before Why"; fi
    others=$(grep -o '^\*\*[^*]*\*\*' "$f" | grep -vxE '\*\*(Why|How|Lineage|Composes with)\.\*\*')
    [ -z "$others" ] || bad "$a: sections other than Why/How/Lineage/Composes with: $(echo $others)"
    words=$(awk '/^\*\*(Lineage|Composes with)\.\*\*/{s=1} !s && NR>1' "$f" | wc -w)
    [ "$words" -le "$MAX_WORDS" ] || bad "$a: why + how is $words words (max $MAX_WORDS)"
    comp=$(sed -n '/^\*\*Composes with\.\*\*/,$p' "$f")
    refs=$(echo "$comp" | grep -o '`[a-z0-9-]*\.md`' | tr -d '`' | sort -u)
    [ -n "$refs" ] || bad "$a: names no other atom under **Composes with.**"
    for r in $refs; do
        [ "$r" = "$a" ] && bad "$a: names itself"
        [ -f "$dir/$r" ] || bad "$a: names $r, which is not an atom in $dir"
    done
    named_by=$(cd "$dir" && grep -l "\`$a\`" $atoms | grep -vx "$a")
    [ -n "$named_by" ] || bad "$a: no other atom names it (an orphan is a list item)"
    grep -qs "\`$a\`" "$dir/README.md" || bad "$a: not named in $dir/README.md"
    [ $this -eq 0 ] && echo "ok   - $a ($words words)"
done
exit $fail
