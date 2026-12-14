#!/bin/sh
# Fetch only the pinned snapshots. Existing checkouts are never reset.
set -eu
cd "$(dirname "$0")/.."
git submodule init
git config --file .gitmodules --name-only --get-regexp '^submodule\..*\.path$' |
while IFS= read -r key; do
    path=$(git config --file .gitmodules "$key")
    pin=$(git rev-parse "HEAD:$path")
    url=$(git config "${key%.path}.url")
    if [ -e "$path/.git" ]; then
        if [ "$(git -C "$path" rev-parse HEAD)" != "$pin" ]; then
            echo "Existing checkout differs at $path. Save edits and update it separately." >&2
            exit 1
        fi
        continue
    fi
    echo "Fetching $path at $pin"
    tmp=$(mktemp -d "dependencies/.snapshot.XXXXXX")
    git -C "$tmp" init -q
    git -C "$tmp" remote add origin "$url"
    git -C "$tmp" fetch -q --no-tags --depth=1 origin "$pin"
    git -C "$tmp" checkout -q --detach "$pin"
    if [ -d "$path" ]; then rmdir "$path"; fi
    mv "$tmp" "$path"
    git submodule absorbgitdirs -- "$path"
done
