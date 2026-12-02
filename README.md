# rust-strong

A strict, tool-enforced quality baseline for Rust: high bar, zero warnings, every rule backed by a gate. It is a Claude Code skill (`SKILL.md`) with drop-in config, and works as a plain template repo without Claude.

## What you get

- `templates/`: Cargo lints (clippy `all` + `pedantic` denied, `nursery`/`cargo` warned, ~40 hand-picked restriction lints), `clippy.toml`, `rustfmt.toml`, `deny.toml`, `typos.toml`, `rust-toolchain.toml`, `.editorconfig`, GitHub Actions CI and `scripts/check.sh`.
- `profiles/laravel-rust/`: the same bar adapted for applications on [Laravel for Rust](https://laravel.com/rust), validated against the official skeleton with a sample resource.
- `SKILL.md`: the gates, the coding rules, how to ratchet an existing codebase, and the decided trade-offs.

## Gates

`fmt`, `clippy -D warnings`, `nextest`, doctests, `cargo doc -D warnings`, `cargo deny`, `cargo machete`, `typos`, coverage floor (85% lines), `cargo semver-checks` (libraries, once released) and an MSRV build.

## Install as a Claude Code skill

```sh
git clone https://github.com/NiekNijland/rust-strong ~/.claude/skills/rust-strong
```

Then ask Claude to "apply rust-strong" to a project. Without Claude, copy the files from `templates/` (or `profiles/laravel-rust/`) into your project and run `scripts/check.sh`.

Tools needed locally: `cargo-nextest`, `cargo-deny`, `cargo-machete`, `typos-cli`; for the full run also `cargo-llvm-cov` (and `cargo-semver-checks` for libraries).

## Calibration

Six existing, otherwise clippy-clean crates had 200 to 700 findings each under this set. All reached zero with 87 to 94% line coverage and no blanket `#[allow]`. Expect a real clean-up round on existing code: start each lint at `warn`, record the count, fix by lint, then flip to `deny`.

## License

MIT
