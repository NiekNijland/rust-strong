# rust-strong profile: laravel-rust application

For apps built on the `laravel-rust` crate (https://laravel.com/rust/docs, skeleton https://github.com/laravel/rust). Validated against skeleton `laravel-rust` 0.1.4, Rust 1.100.1, with a sample `posts` resource added. Everything in the generic kit stays, except the items below.

## Differences from the generic kit

### Cargo.lints.toml

Relaxed (each fires on skeleton or macro output and cannot be fixed in app code):

| Lint | Level | Why |
| --- | --- | --- |
| `missing_docs` | allow | App crate, nothing published. 42 sites on the bare skeleton: every `pub mod`, handler, route fn, model field, and the `#[factory]`, `#[middleware]`, `#[seeder]` expansions. |
| `clippy::missing_errors_doc`, `missing_panics_doc` | allow | Every handler returns `laravel::Result`. Follows `missing_docs`. |
| `unreachable_pub` | allow | `laravel make:migration` stubs `pub async fn migrate`, and `tests/` imports `app::*`, so modules must be `pub`. |
| `unused_qualifications` | allow | `#[command]` with an `Inject<T>` parameter expands to a redundant path. A function-level `#[expect]` did not suppress it. |
| `clippy::impl_trait_in_params` | allow | `#[model]` and `#[factory]` generate `impl Into<T>` setters (10 sites on `User` and `UserFactory`). |
| `clippy::same_name_method` | allow | `#[model]` generates an inherent `find` beside the trait method. |
| `clippy::must_use_candidate` | allow | `#[policy]` abilities and `pub fn create()` helpers. Not API in an app. |
| `clippy::tests_outside_test_module` | allow | `#[laravel::test]` expands to `#[test]`; tests live in `tests/*.rs`. Fired once per test. |
| `clippy::multiple_crate_versions` | allow | 22 duplicate crates, all from the framework tree. |
| rustdoc `missing_crate_level_docs` | removed | Follows `missing_docs`. |

Kept at deny (verified by probes in a test and a console command): `unwrap_used`, `expect_used`, `panic`, `todo`, `indexing_slicing`, `string_slice`, `print_stdout`, `print_stderr`, `dbg_macro`, `missing_debug_implementations`, `return_self_not_must_use`, `unused_async_trait_impl`. The `allow-*-in-tests` options in `clippy.toml` do apply to `#[laravel::test]`, including helper functions in `tests/*.rs`.

Added: `[package.metadata.cargo-machete] ignored = ["serde", "thiserror", "tokio"]`.

### clippy.toml

`msrv = "1.99"`, Laravel doc idents, and `std::time::SystemTime::now` disallowed (use `laravel::now()` so tests can time travel). Test allowances unchanged.

### rustfmt.toml

`max_width = 120` (skeleton value) plus the kit's two shorthand options.

### deny.toml

Added licences actually required by the tree: `BSL-1.0` (`ryu`, `whoami`, `xxhash-rust`, permissive Boost licence) and `CDLA-Permissive-2.0` (`webpki-roots`, `webpki-root-certs`, permissive data licence). Added `[licenses.private] ignore = true` for the unpublished app crate. `multiple-versions = "allow"` because the 22 duplicates come from the framework. `r-efi` (LGPL-2.1-or-later) is satisfied through its `MIT OR Apache-2.0` alternative, so LGPL is not allowed. Written with 4-space indent because the frontend formatter (`vp check`) formats `*.toml` and fails on 2-space arrays.

### ci.yml

Skeleton's Postgres 18 service and `CARGO_BUILD_BUILD_DIR` override, jobs for Rust, supply chain, coverage (with Postgres), MSRV and frontend (`types:check`, `check`, `build`). 4-space YAML, as `vp check` requires. No semver job (app).

### scripts/check.sh

Rust gates, `cargo machete --with-metadata` (plain `machete` flags `laravel-rust` because its lib is named `laravel`), then `npm run types:check` and `npm run check`. Fails early without `DATABASE_URL` or `.env`. `FULL=1` adds coverage and the asset build.

### Not included

`.editorconfig` (rustfmt and the frontend formatter own formatting), `semver-checks`.

## Skeleton edits needed to pass (all small)

- `#[derive(Debug)]` on `ExampleEvent` and `HandleInertiaRequests`.
- `#[must_use]` on `UserFactory::unverified`.
- `inertia::Middleware::share` rewritten as `fn ... -> impl Future<Output = ...> + Send` with `std::future::ready(...)` (`unused_async_trait_impl`).
- `Cargo.lock` committed (the skeleton ships none and `--locked` needs it).

## Apply

From the app root, with `$P` pointing at this directory:

```sh
cp $P/clippy.toml $P/rustfmt.toml $P/deny.toml $P/typos.toml $P/rust-toolchain.toml .
mkdir -p scripts && cp $P/scripts/check.sh scripts/ && chmod +x scripts/check.sh
cp $P/.github/workflows/ci.yml .github/workflows/ci.yml
```

Then replace everything from `[lints.rust]` onward in `Cargo.toml` with `$P/Cargo.lints.toml` (it also carries the machete block), set `rust-version`, `msrv` in `clippy.toml` and `MSRV` in `ci.yml` to the same number, run `cargo generate-lockfile` and commit `Cargo.lock`, append `AGENTS.snippet.md` to `AGENTS.md`, and run `DATABASE_URL=... FULL=1 scripts/check.sh`.

Existing app with many violations: set the lint to `warn`, record the count, fix by lint, then flip to `deny`; never raise the count.
