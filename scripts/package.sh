#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
version=$(jq -er '.KPlugin.Version' "$project_dir/metadata.json")
archive="$project_dir/dist/llamacpp-models-plasma-controller-$version.plasmoid"
checksum="$archive.sha256"

if [[ -e "$archive" || -e "$checksum" ]]; then
    echo "Release artifact already exists for version $version" >&2
    exit 1
fi

mkdir -p "$project_dir/dist"
(
    cd "$project_dir"
    zip -qr "$archive" contents metadata.json LICENSE
)
sha256sum "$archive" > "$checksum"

echo "$archive"
echo "$checksum"
