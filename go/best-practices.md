# Go Best Practices

A practical guide for writing readable, maintainable, and reliable Go. Follow the conventions of the surrounding codebase when they are established; prefer simple, idiomatic Go over clever abstractions.

This guide is informed by the [Google Go Style Guide: Best practices](https://google.github.io/styleguide/go/best-practices.html) and official Go resources listed at the end. The reference site could not be fetched in this environment, so this is an original synthesis rather than a reproduction.

## Formatting and organization

- Format Go source with `gofmt`; do not hand-align code or debate formatting.
- Keep packages focused and cohesive. Choose short, meaningful package names; avoid generic names such as `util`, `common`, or `base` when a domain-specific name fits.
- Keep APIs small. Add abstraction only when it makes the code easier to understand or change.
- Prefer a few clear functions over deeply nested logic. Use early returns to handle exceptional cases and reduce indentation.
- Avoid package-level mutable state. Pass dependencies explicitly, especially in tests and concurrent code.

## Names and documentation

- Use concise, descriptive names. Names should make sense in their scope: short names are suitable for small local scopes, while exported APIs and long-lived values benefit from precision.
- Use `MixedCaps` and `MixedCaps`, not underscores, in Go identifiers. Initialisms keep consistent capitalization (`URL`, `HTTP`, `ID`).
- Do not repeat the package name in exported identifiers: prefer `http.Client` to `http.HTTPClient`.
- Export identifiers only when callers outside the package need them. Document every exported declaration with a comment beginning with its name; explain behavior and constraints, not just the type.
- Keep comments accurate and useful. Prefer improving the code over adding comments that merely restate it.

## Types, interfaces, and errors

- Let the type system express invariants. Use concrete types by default; define interfaces where they are consumed, and keep them focused on the behavior a caller needs.
- Accept interfaces and return concrete types in most APIs. Avoid introducing interfaces solely to mock a single implementation.
- Use zero values deliberately where practical, and make constructors necessary only when initialization or invariants require them.
- Return errors explicitly. Add context while preserving the cause with `%w` when callers may need to inspect or unwrap it. Avoid errors that duplicate information already available to the caller.
- Compare or classify errors with `errors.Is` and `errors.As`, rather than matching error strings. Use sentinel errors sparingly and define typed errors when structured details matter.
- Handle each error at the appropriate boundary: recover, add useful context, or return it. Do not discard errors without a deliberate reason.
- Do not use `panic` for ordinary failures or expected invalid input. Reserve it for unrecoverable programmer errors or violated internal invariants.

## Concurrency and context

- Start with synchronous code. Add concurrency only when it improves throughput, latency, or responsiveness enough to justify the coordination cost.
- Make goroutine ownership and shutdown explicit. Every goroutine should have a clear way to finish; ensure channels are closed by their sender and avoid sends to channels whose receiver may have exited.
- Protect shared mutable state with a clear synchronization strategy. Do not rely on timing or unsynchronized access; run `go test -race` where appropriate.
- Use channels to communicate ownership or coordinate work, and mutexes to protect shared state when that is simpler. Neither primitive is inherently preferable in every case.
- Pass `context.Context` as the first parameter for operations that may be canceled or have deadlines. Do not store contexts in structs or pass `nil`; use `context.Background()` at a top-level entry point or `context.TODO()` temporarily when a context is not yet available.
- Propagate cancellation and deadlines to downstream calls, and always call the cancellation function returned by `context.WithCancel`, `WithTimeout`, or `WithDeadline`, usually with `defer`. Do not use context values for optional parameters; reserve them for request-scoped data crossing API boundaries.

## APIs and resources

- Keep public APIs stable and unsurprising. Validate input at boundaries, and make ownership and mutability clear.
- Avoid unnecessary pointers, conversions, reflection, and generics. Use each when it meaningfully improves semantics or reuse.
- Close resources such as files and response bodies promptly. Check errors from operations that can fail, including `Close` when its result is meaningful.
- Use `defer` for cleanup when it keeps lifetime management clear; in tight loops, ensure deferred cleanup does not retain resources until the whole function returns.
- Do not retain slices or pointers to data beyond its valid lifetime; copy when ownership or mutation requires it.

## Testing

- Write focused unit tests for individual package behavior, and integration tests for interactions with real dependencies or multiple components. Keep both deterministic and independent of execution order.
- Use short, descriptive test names that state the behavior or scenario, not long sentences. In table-driven tests, give each case a concise `name` and use it in a subtest (`t.Run(tc.name, ...)`) so failures identify the scenario.
- Mark integration tests with the `integration` build label and keep them separate from the default unit-test run. For Go, use the `integration` build constraint at the top of each integration test file and run them explicitly with `go test -tags=integration ./...`.
- Cover success, invalid input, boundary conditions, and failure paths. Avoid brittle assertions on full error text unless the text is part of the contract.
- Use `t.Helper()` in test helpers. Use `t.Cleanup()` for cleanup, and do not call `t.Fatal` from goroutines other than the test goroutine.
- Prefer a small number of focused tests over large fixtures. Add `-race` for concurrency-sensitive packages.
- Benchmarks should reflect realistic workloads. Use `b.ResetTimer()` when setup work precedes the measurement.

Example integration test file header:

```go
//go:build integration

package store_test
```

## Project Makefile

Every Go project should provide a `Makefile` with consistent targets so contributors and CI use the same commands:

- `make run` builds and runs the application.
- `make integTest` runs only integration tests by selecting the `integration` build label, for example `go test -tags=integration ./...`.
- `make release` runs the full unit test suite and builds release artifacts. Integration tests remain an explicit target and are not silently included in release unless the project requires them.

Use the project’s actual entry point and build output in the run and release recipes. Declare targets `.PHONY` and ensure failures from any build or test command fail the target.

## Tooling and dependencies

- Keep `go.mod` and `go.sum` checked in for modules. Avoid adding dependencies for functionality that is simple to implement correctly with the standard library.
- Use the Go toolchain consistently: `gofmt`, `go test ./...`, `go vet ./...`, and, when relevant, `go test -race ./...`.
- Treat lint tools as supplemental checks, not substitutes for readable code, tests, or review.
- Keep builds reproducible. Pin and update dependencies deliberately, and review dependency changes for maintenance and security implications.

## Further reading

- [Google Go Style Guide: Best practices](https://google.github.io/styleguide/go/best-practices.html)
- [Effective Go](https://go.dev/doc/effective_go)
- [Go Code Review Comments](https://go.dev/wiki/CodeReviewComments)
- [Go: context package](https://go.dev/blog/context)
- [Go Modules Reference](https://go.dev/ref/mod)
- [Go testing package](https://pkg.go.dev/testing)
