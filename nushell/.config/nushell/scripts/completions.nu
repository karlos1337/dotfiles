# Regenera los módulos de completado que nushell carga desde el directorio autoload.
# Uso: nu ~/.config/nushell/scripts/completions.nu [herramienta ...]
def main [
    ...tools: string    # Herramientas. Por defecto las tres que ya se generan.
] {
    let dir = $nu.user-autoload-dirs | first
    mkdir $dir
    let tools = if ($tools | is-empty) { [git docker kubectl] } else { $tools }
    for t in $tools {
        let out = ($dir | path join $"($t)-completions.nu")
        generate completions $t | save --force $out
        print $"generado ($out)"
    }
}
