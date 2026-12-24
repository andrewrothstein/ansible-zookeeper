#!/usr/bin/env sh
set -e
MIRROR=https://archive.apache.org/dist/zookeeper

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

fetch()
{
    curl -fsSL --proto '=https' --tlsv1.2 "$@"
}

dl_ver()
{
    ver="$1"
    prefix="${2:-apache-zookeeper}"
    suffix="${3:--bin}"
    file="${prefix}-${ver}${suffix}.tar.gz"
    url="${MIRROR}/zookeeper-${ver}/${file}"
    lfile="${DIR}/${file}"

    # upstream publishes a sha512 next to every release artifact
    want512=$(fetch "${url}.sha512" | awk 'NR == 1 { print tolower($1) }')
    if ! printf '%s' "$want512" | grep -Eq '^[0-9a-f]{128}$'; then
        echo "ERROR: no valid sha512 at ${url}.sha512" >&2
        exit 1
    fi

    fetch -o "$lfile" "$url"

    got512=$(sha512sum "$lfile" | awk '{print $1}')
    if [ "$got512" != "$want512" ]; then
        echo "ERROR: sha512 mismatch for ${url}: got ${got512}, upstream says ${want512}" >&2
        exit 1
    fi
    sum=$(sha256sum "$lfile" | awk '{print $1}')
    rm -f "$lfile"
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: no valid sha256 for ${url}" >&2
        exit 1
    fi

    printf "  # %s\n" "$url"
    printf "  '%s': sha256:%s\n" "$ver" "$sum"
}

for v in "${@:-3.10.0}"; do
    dl_ver "$v"
done
