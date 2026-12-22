#!/usr/bin/env bash
# Writes a new version into the package in the current folder: run by
# `cog bump` in each package it bumps (cog.toml), with the version as the
# only argument. In a pubspec.yaml a build number after the version
# (`0.2.0+3`, Android's version code) goes up by one; in a Cargo.toml the
# version is written, and in its Cargo.lock to match: the package's own,
# or, in a workspace's (connectd's), the one its members share, written
# for each member.
set -euo pipefail

version="$1"
if [ -f pubspec.yaml ]; then
  old="$(sed -nE 's/^version: *//p' pubspec.yaml)"
  case "$old" in
    *+*) version="$version+$((${old##*+} + 1))" ;;
  esac
  sed -i -E "s/^version: .*/version: $version/" pubspec.yaml
elif [ -f Cargo.toml ]; then
  if grep -q '^\[workspace\.package\]' Cargo.toml; then
    members="$(sed -nE 's/^members = \[(.*)\]/\1/p' Cargo.toml | tr -d '" ' | tr ',' ' ')"
    names="$(for member in $members; do sed -nE 's/^name = "(.*)"/\1/p' "$member/Cargo.toml" | head -1; done)"
  else
    names="$(sed -nE 's/^name = "(.*)"/\1/p' Cargo.toml | head -1)"
  fi
  sed -i -E "0,/^version = .*/s//version = \"$version\"/" Cargo.toml
  for name in $names; do
    sed -i -E "/^name = \"$name\"$/{n;s/^version = .*/version = \"$version\"/}" Cargo.lock
  done
else
  echo "set-version: no pubspec.yaml or Cargo.toml in $PWD" >&2
  exit 1
fi
