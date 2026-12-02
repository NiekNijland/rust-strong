## Rust quality gates (rust-strong, laravel-rust profile)

Every change must leave `scripts/check.sh` green. `FULL=1 scripts/check.sh` adds coverage and the asset build and is what CI runs. Tests need Postgres: set `DATABASE_URL` or keep it in `.env`.

Gates, in order: `cargo fmt --all --check`, `cargo clippy --workspace --all-targets --all-features --locked -- -D warnings`, `cargo nextest run`, `cargo test --doc`, `cargo doc` with `-D warnings`, `cargo deny check`, `cargo machete --with-metadata`, `typos`, `npm run types:check`, `npm run check`. Coverage floor is 85 percent of lines.

### Lint rules

- Lints live in `[lints.*]` in `Cargo.toml`. Never lower a lint level, add a crate-level `#![allow]`, or write `#[allow(...)]`.
- If a lint is wrong for one specific spot, use `#[expect(lint, reason = "...")]` on the smallest item. It must carry a reason and it fails the build once it is no longer needed. List new `#[expect]` uses in the PR description.
- Some lints cannot be silenced on macro output (`#[model]`, `#[factory]`, `#[command]`). Those are relaxed globally in `Cargo.toml` with a comment. Do not add to that list without recording the macro and the reason there.
- `unwrap`, `expect`, `panic!`, `todo!`, `unimplemented!`, `unreachable!`, `dbg!`, `println!`, `eprintln!`, indexing and string slicing are denied in application code. Use `?`, `get`, iterators, `console.line(...)` and `tracing`. They are allowed inside tests only.
- Every handler, model, input struct, policy and event derives or implements `Debug` (`missing_debug_implementations` is denied). Put `#[derive(Debug)]` above `#[laravel::input]`, on policy unit structs and on events.
- Factory states take `self` and return `Self`: mark them `#[must_use]`.
- Trait impls that have no `.await` (for example `inertia::Middleware::share`) are written as `fn ... -> impl Future<Output = ...> + Send` returning `std::future::ready(...)`, not as `async fn`.
- Read the clock with `laravel::now()`, never `SystemTime::now()` (denied via `clippy.toml`).
- No comments that narrate code. A comment explains a non-obvious why in one line. No em-dashes anywhere.
- Handlers stay `pub` because `tests/` imports `app::*`. New migrations keep the stubbed `pub async fn migrate`.

### Tests

- Feature tests live in `tests/<resource>.rs`, one file per resource, with `#[laravel::test]` and `Application`. Jobs, listeners and scheduled logic get their own files.
- Test names state behaviour: `authors_can_update_their_post`, `other_users_cannot_delete_a_post`.
- Per endpoint: guest, unauthorized or cross-tenant, invalid input, happy path with the persisted state asserted.
- Link with `route!(posts::update, &post)?`, never a hand-built path, and never hardcode auto-increment ids.
- Name fakes (`let queue = queue::fake();`), never `let _ =`.
- No mocks of the query builder. Use factories and the rolled-back test database.

### Dependencies

- `cargo deny` allows the licences listed in `deny.toml` only. Adding a licence needs a justification in the PR.
- `serde`, `thiserror` and `tokio` are listed in `[package.metadata.cargo-machete]` because only macros or future code use them. Do not extend that list for a dependency your own code does not need.
- Commit `Cargo.lock`. CI builds with `--locked`.
