#!/usr/bin/env bash
# Preview markdown en terminal: glow + mermaid-ascii.
# Bloques ```mermaid se convierten a ASCII art antes de renderizar.
# Uso: md-glow.sh <archivo.md>   (ancho: GLOW_WIDTH, default 100)
set -euo pipefail

file="${1:?uso: md-glow.sh <archivo.md>}"
[[ -f $file ]] || { echo "no existe: $file" >&2; exit 1; }

tmp_out="$(mktemp /tmp/md-glow-XXXXXX.md)"
trap 'rm -f "$tmp_out"' EXIT

awk '
/^```[ \t]*mermaid/ {
    in_block = 1; buf = ""; n++
    print "```"
    next
}
in_block && /^```[ \t]*$/ {
    mmd = sprintf("/tmp/.mdglow.%d.%d.mmd", PROCINFO["pid"], n)
    asc = mmd ".txt"
    printf "%s", buf > mmd; close(mmd)
    ret = system(sprintf("npx --yes mermaid-ascii -f %s > %s 2>/dev/null", mmd, asc))
    if (ret == 0) {
        while ((getline line < asc) > 0) print line
        close(asc)
    } else {
        printf "```mermaid\n%s```", buf
    }
    system(sprintf("rm -f %s %s", mmd, asc))
    in_block = 0
    print "```"
    next
}
in_block { buf = buf $0 "\n"; next }
{ print }
' "$file" > "$tmp_out"

exec glow -p -w "${GLOW_WIDTH:-100}" "$tmp_out"
