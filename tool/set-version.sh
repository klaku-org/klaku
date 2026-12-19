#!/usr/bin/env bash
# Writes a new version into the package in the current folder: run by
# `cog bump` in each package it bumps (cog.toml), with the version as the
# only argument. In a pubspec.yaml a build number after the version
# (`0.2.0+3`, Android's version code) goes up by one; in the compositor's
# Cargo.toml the version is written, and in its Cargo.lock to match.
set -euo pipefail

version="$1"
if [ -f pubspec.yaml ]; then
  old="$(sed -nE 's/^version: *//p' pubspec.yaml)"
  case "$old" in
    *+*) version="$version+$((${old##*+} + 1))" ;;
  esac
  sed -i -E "s/^version: .*/version: $version/" pubspec.yaml
elif [ -f Cargo.toml ]; then
  name="$(sed -nE 's/^name = "(.*)"/\1/p' Cargo.toml | head -1)"
  sed -i -E "0,/^version = .*/s//version = \"$version\"/" Cargo.toml
  sed -i -E "/^name = \"$name\"$/{n;s/^version = .*/version = \"$version\"/}" Cargo.lock
else
  echo "set-version: no pubspec.yaml or Cargo.toml in $PWD" >&2
  exit 1
fi
