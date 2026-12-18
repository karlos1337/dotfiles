#!/usr/bin/env bash
# Preview markdown en navegador con render real de mermaid.
# pandoc -> HTML + mermaid.js (CDN) -> xdg-open
# Uso: md-browser.sh <archivo.md>   (tema mermaid: MERMAID_THEME, default dark)
set -euo pipefail

file="$(realpath "${1:?uso: md-browser.sh <archivo.md>}")"
[[ -f $file ]] || { echo "no existe: $file" >&2; exit 1; }

theme="${MERMAID_THEME:-dark}"
out="/tmp/.md-preview-$(basename "$file").html"

body="$(pandoc -f gfm -t html5 "$file" \
  | sed -e 's|<pre class="mermaid"><code>|<pre class="mermaid">|' \
        -e 's|</code></pre>|</pre>|')"

cat > "$out" <<HTML
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<title>$(basename "$file")</title>
<style>
  :root { color-scheme: dark; }
  body { max-width: 60rem; margin: 2rem auto; padding: 0 1rem;
         font-family: -apple-system, "Segoe UI", Roboto, sans-serif;
         line-height: 1.6; color: #abb2bf; background: #282c34; }
  pre { background: #21252b; padding: 1em; border-radius: 6px; overflow-x: auto; }
  code { font-family: "JetBrains Mono", "Fira Code", monospace; font-size: 0.9em; }
  pre.mermaid { background: transparent; text-align: center; }
  /* escalar diagramas al ancho completo del contenedor */
  pre.mermaid svg { width: 100% !important; max-width: none !important; height: auto !important; }
  table { border-collapse: collapse; } th, td { border: 1px solid #3e4451; padding: 6px 12px; }
  a { color: #61afef; } h1, h2, h3 { color: #e6e6e6; }
  blockquote { border-left: 4px solid #61afef; margin: 0; padding-left: 1em; color: #7f848e; }
</style>
<script type="module">
  import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs';
  mermaid.initialize({ startOnLoad: true, theme: '${theme}' });
</script>
</head>
<body>
${body}
</body>
</html>
HTML

# GLOW width equivalente no aplica aquí; abrir si no es test
if [[ ${MD_NO_OPEN:-0} != 1 ]]; then
  setsid xdg-open "$out" >/dev/null 2>&1
fi
