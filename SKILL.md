---
name: rust-strong
description: Niek's strict quality baseline for Rust projects (libraries, apps and Laravel for Rust applications). Use when starting a Rust project, adding quality gates/CI/lints to one, tightening an existing one, or reviewing Rust code against the house standard. Provides drop-in config (Cargo lints, clippy, rustfmt, deny, CI, check script) and the coding rules behind them.
---

# rust-strong

High bar, zero warnings, every rule enforced by a tool. If a rule cannot be enforced by a tool, it is a review item, not a rule.

## Apply to a project

1. Detect: `Cargo.toml` is a lib, bin or workspace. Read it and `rust-toolchain.toml` first.
2. Copy from `templates/` next to this file (never overwrite without diffing; merge into existing files):
   - `Cargo.lints.toml`: paste the `[lints.*]` tables into `Cargo.toml` (workspace: `[workspace.lints.*]` and `[lints] workspace = true` per crate).
   - `clippy.toml`, `rustfmt.toml`, `deny.toml`, `rust-toolchain.toml`, `.editorconfig`, `typos.toml`.
   - `.github/workflows/ci.yml`, `scripts/check.sh`.
3. Set `rust-version` (MSRV) in `Cargo.toml` and in `ci.yml` (`MSRV` env) and `clippy.toml` (`msrv`). Same number in all three.
4. Libraries only: after the first published release set `if: false` to `true` on the `semver` job in ci.yml and run `SEMVER=1 FULL=1 scripts/check.sh`. It needs a published baseline, so keep it off until then. Apps: delete it.
5. Integration tests: put `#![cfg(test)]` at the top of every `tests/*.rs` file (satisfies `tests_outside_test_module`; do not `#[expect]` it per file).
6. Run `scripts/check.sh`. Fix everything. Do not add `#[allow]` to silence a lint unless the lint is wrong for that spot, and then use `#[expect(lint, reason = "...")]` so it fails when it becomes unnecessary.
7. Existing codebase with many violations: do not lower the bar. Ratchet: start with the lint as `warn`, record the count, fix in batches by lint, then flip to `deny`. Never merge a change that raises the count.

## Profiles

- Generic kit (`templates/`): libraries and plain Rust apps.
- `profiles/laravel-rust/`: applications built on Laravel for Rust (https://laravel.com/rust). Read `profiles/laravel-rust/PROFILE.md` first; it lists what is relaxed against the generic kit (macro-generated code) and why, plus the exact apply steps. Use its files instead of the generic templates, and append its `AGENTS.snippet.md` to the app's `AGENTS.md`.

## Gates (all must pass, in this order)

| # | Command | Replaces |
|---|---|---|
| 1 | `cargo fmt --all --check` | Pint |
| 2 | `cargo clippy --workspace --all-targets --all-features --locked -- -D warnings` | PHPStan + Rector |
| 2b | `cargo clippy --workspace --lib --bins --locked -- -D warnings` (default features, no tests) | dead code that only test/feature code uses |
| 3 | `cargo nextest run --workspace --all-features --locked` | PHPUnit |
| 4 | `cargo test --workspace --doc --all-features --locked` | doc examples are tests |
| 5 | `RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --all-features --locked` | broken links, missing docs |
| 6 | `cargo deny check` | composer audit + licences + duplicates |
| 7 | `cargo machete` | unused dependencies |
| 8 | `typos` | typo check |
| 9 | `cargo llvm-cov nextest --fail-under-lines 85` (CI) | coverage floor |
| 10 | `cargo semver-checks` (libraries, CI) | accidental breaking changes |
| 11 | MSRV build: `cargo +<MSRV> check --all-features --locked` (CI) | |
| weekly | `cargo mutants` (optional, scheduled) | Infection |

## Coding rules (enforced by the lints in the templates)

- No `unwrap`, `expect`, `panic!`, `todo!`, `unimplemented!`, `dbg!`, `println!`/`eprintln!` in library code. Tests may use them (clippy.toml allows it). Binaries print only in `main`/CLI modules.
- No `unsafe` (`forbid`). If a project truly needs it: isolate in one module, `#![deny(unsafe_op_in_unsafe_fn)]`, `// SAFETY:` on every block, and justify in the README.
- No indexing or slicing that can panic: use `get`, iterators, `split_at_checked`.
- Errors: library crates define one `Error` enum with `thiserror`, `#[non_exhaustive]`, with source chaining. Applications use `anyhow`/`color-eyre` only at the edge. Never `Box<dyn Error>` in a public API, never `String` errors.
- Every public item has a doc comment. Fallible fns have `# Errors`, panicking ones are forbidden so no `# Panics`. Examples are doctests; network examples use `no_run`.
- Public enums and structs that may grow are `#[non_exhaustive]`. Builders and pure getters that return values are `#[must_use]`.
- Make illegal states unrepresentable: newtypes for ids/units, enums instead of booleans or stringly types, `Option` over sentinel values. Parse, do not validate (`TryFrom`/`FromStr` at the boundary).
- Prefer `&str`/slices in parameters. Where ownership is needed use a named generic (`fn f<S: Into<String>>(s: S)`), not `impl Trait` in argument position (`impl_trait_in_params` is denied). No needless `clone()`.
- Async: no blocking calls on the runtime, no holding a lock across `.await`, every external call has a timeout.
- No comments that restate code. Doc comments (`///`) on public items are the documentation. No em-dashes in text.
- Dependencies: minimal, `default-features = false`, features listed explicitly, one version per crate where possible (`cargo deny` warns on duplicates). New dependency needs a reason.
- Tests: behaviour-named (`it_rejects_empty_slug`), fixtures in `tests/fixtures`, no network in default test runs (`#[ignore]` live tests), property tests (`proptest`) for parsers and encoders, snapshot tests (`insta`) for large structured output.

## Known trade-offs (decided, do not re-litigate)

- `multiple_crate_versions` and `redundant_pub_crate` are allowed: duplicates come from transitive deps (`cargo deny` reports them) and `redundant_pub_crate` contradicts `unreachable_pub`.
- Typical justified `#[expect]` spots: `cast_possible_truncation`/`cast_precision_loss` in one numeric helper module, `unused_self` on stateless parser structs, `struct_field_names`/`struct_excessive_bools` on DTOs that mirror a wire format, `async_fn_in_trait` on internal traits. Keep each `reason` specific.
- Calibration: a fresh, otherwise clippy-clean port had 200-500 findings under this set. Expect a real clean-up round; coverage 85-95% was reachable on all six.

## Cargo.toml hygiene

- `edition = "2024"`, `rust-version` set, `publish = false` until deliberately released, `resolver = "3"` for workspaces.
- `[profile.release]`: `lto = "thin"`, `strip = true`, `codegen-units = 1` for binaries, `panic = "abort"` only for binaries that do not rely on unwinding.
- Commit `Cargo.lock` for binaries and for libraries that run CI with `--locked` (this house does).

## Review checklist (not tool-enforceable)

Naming says what, not how. One responsibility per module. Error messages say what failed and with which input. No speculative generality. Public API surface is as small as it can be (`pub(crate)` by default). Behaviour change has a test that fails without it.

## Maintenance

Tool versions drift: when bumping the toolchain, re-run `cargo clippy` with the new stable and fix new lints instead of allowing them. Keep `deny.toml` advisories current (`cargo deny fetch`).
