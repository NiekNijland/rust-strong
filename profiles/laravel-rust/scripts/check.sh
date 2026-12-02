#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

step() { printf '\n==> %s\n' "$1"; }

if [ -z "${DATABASE_URL:-}" ] && [ ! -f .env ]; then
  echo "DATABASE_URL is not set and .env is missing: tests need Postgres" >&2
  exit 1
fi

step "fmt";        cargo fmt --all --check
step "clippy";     cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
step "tests";      cargo nextest run --workspace --all-features --locked
step "doctests";   cargo test --workspace --doc --all-features --locked
step "docs";       RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --all-features --locked
step "deny";       cargo deny check
step "machete";    cargo machete --with-metadata
step "typos";      typos
step "types";      npm run types:check
step "frontend";   npm run check

if [ "${FULL:-0}" = "1" ]; then
  step "coverage";   cargo llvm-cov nextest --workspace --all-features --locked --fail-under-lines 85
  step "build";      npm run build
fi

printf '\nall gates green\n'
