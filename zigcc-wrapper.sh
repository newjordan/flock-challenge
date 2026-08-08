#!/usr/bin/env bash
# zig cc wrapper: translate cc-rs / clang-style Darwin flags to zig 0.13 syntax.
args=()
for a in "$@"; do
  case "$a" in
    --target=arm64-apple-macosx) args+=("-target" "aarch64-macos") ;;
    --target=aarch64-apple-darwin) args+=("-target" "aarch64-macos") ;;
    --target=arm64-apple-darwin) args+=("-target" "aarch64-macos") ;;
    -march=*) args+=("-mcpu=apple_m3") ;;
    *) args+=("$a") ;;
  esac
done
exec zig cc "${args[@]}"
