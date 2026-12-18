#!/usr/bin/env nu
# Build a pacstall recipe for nushell-bin at a given release.
#
# The upstream recipe (pacstall-programs, packages/nushell-bin) already does the
# right thing: it downloads the official tarball and checks its sha256. It just
# lags behind upstream, so this takes that recipe, sets the version, and fills
# the checksums from the release's own SHA256SUMS.
#
#   nu nushell-pacstall.nu             # latest release
#   nu nushell-pacstall.nu 0.117.0     # a given release
#   nu nushell-pacstall.nu --install   # then hand it to `sudo pacstall -I`

const REPO = "nushell/nushell"
const UPSTREAM = "https://raw.githubusercontent.com/pacstall/pacstall-programs/master/packages/nushell-bin/nushell-bin.pacscript"

def checksum [sums: string, file: string] {
    let hash = $sums
        | parse --regex '(?<hash>[0-9a-f]{64})\s+\*?(?<file>\S+)'
        | where file == $file
        | get --optional 0.hash
        | default ""
    if ($hash | is-empty) {
        error make { msg: $"no checksum for ($file) in SHA256SUMS" }
    }
    $hash
}

# `http get --raw` hands back binary or a string depending on the response
# headers, so normalise it.
def fetch [url: string] {
    let body = http get --raw $url
    if ($body | describe) == "binary" { $body | decode utf-8 } else { $body | into string }
}

def main [
    release?: string    # Release tag, for example 0.117.0. Defaults to the latest.
    --install (-i)      # Run `sudo pacstall -I` on the recipe once it is written.
] {
    let release = if $release == null {
        http get $"https://api.github.com/repos/($REPO)/releases/latest" | get tag_name
    } else {
        $release
    }
    if not ($release =~ '^\d+\.\d+\.\d+$') {
        error make { msg: $"($release) does not look like a release tag" }
    }

    let base = $"https://github.com/($REPO)/releases/download/($release)"
    let sums = fetch $"($base)/SHA256SUMS"
    let amd64 = checksum $sums $"nu-($release)-x86_64-unknown-linux-gnu.tar.gz"
    let arm64 = checksum $sums $"nu-($release)-aarch64-unknown-linux-gnu.tar.gz"

    # A plain "..." string does not interpolate (x) when an escaped quote comes
    # right before it, so these use the explicit $"..." form. The parentheses
    # that belong to the recipe are escaped as \( and \).
    let set_version = $"pkgver=\"($release)\""
    let set_amd64 = $"sha256sums_amd64=\(\"($amd64)\"\)"
    let set_arm64 = $"sha256sums_arm64=\(\"($arm64)\"\)"

    let recipe = fetch $UPSTREAM
        | str replace --regex '(?m)^pkgver="[^"]*"' {|| $set_version }
        | str replace --regex '(?m)^sha256sums_amd64=\("[0-9a-f]*"\)' {|| $set_amd64 }
        | str replace --regex '(?m)^sha256sums_arm64=\("[0-9a-f]*"\)' {|| $set_arm64 }
    for expected in [$set_version $set_amd64 $set_arm64] {
        if not ($recipe | str contains $expected) {
            error make { msg: "upstream recipe changed shape; patch it by hand" }
        }
    }

    # pacstall takes the package name from the file name, so it has to be
    # <pkgname>.pacscript. One directory per release keeps them apart.
    let dir = $nu.cache-dir | path join "pacstall" $release
    mkdir $dir
    let out = $dir | path join "nushell-bin.pacscript"
    $recipe | save --force $out

    let check = do { ^bash -n $out } | complete
    if $check.exit_code != 0 {
        error make { msg: $"generated recipe does not parse: ($check.stderr)" }
    }

    print $"release: ($release)"
    print $"sha256:  ($amd64)"
    print $"recipe:  ($out)"
    if $install {
        ^sudo pacstall -I $out
    } else {
        print $"next:    sudo pacstall -I ($out)"
    }
}
