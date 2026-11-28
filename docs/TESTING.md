# Testing with Spectre Lab

[Current README](../README.md) · [AgentServer 0.4](SPECTRE_0_4.md) · [Migration](MIGRATING_TO_0_4.md)

## Generate a case

```console
mix spectre_lab.gen.test MyApp.PaymentPlaybackTest
```

Use `--path test/contracts` for another project-relative directory,
`--dry-run` to validate without writing, and `--force` only for an intentional
replacement of an existing regular file. The generator never follows a
symlinked destination parent and refuses paths outside the current project.

The generated test uses `Spectre.Lab.TestCase`. Each test receives:

- `sandbox`: an unregistered DynamicSupervisor;
- `io_fuse`: an unregistered I/O fuse that starts closed.

Start test-owned processes with `start_lab_child/2` so ExUnit tears down the
whole supervised unit. Names, registries, ETS tables, external services, and
processes created outside that sandbox remain the caller's responsibility.

## Route side effects explicitly

```elixir
assert {:error, :live_io_blocked} =
         Spectre.Lab.IOFuse.dispatch(io_fuse, fn -> MyHTTP.post(payload) end)

:ok = Spectre.Lab.IOFuse.open(io_fuse)
assert {:ok, response} =
         Spectre.Lab.IOFuse.dispatch(io_fuse, fn -> MyHTTP.post(payload) end)
```

The fuse does not discover or intercept direct I/O. Put `dispatch/2` around the
adapter call being tested, or inject an adapter that does so. The
`assert_no_live_io/2` helper checks synchronous authorizations completed while
its function runs; it is not a proof about unrelated or later asynchronous
work.

## Scripted transport

Use `Spectre.Lab.Inference.StreamScript.text!/2` to create ordered provider events and
`Spectre.Lab.Inference.StreamAdapter` to pull them. The adapter supports split
UTF-8, demand, cancellation and cursor-based resume. Its observer receives lifecycle
messages. The Spectre stream-adapter conformance runner checks transport bounds.

## Project gates

The development suite uses matching Spectre 0.4 and Ledger feature-branch
checkouts through explicit path overrides:

```console
SPECTRE_PATH=../spectre SPECTRE_LEDGER_PATH=../spectre_ledger mix deps.get
SPECTRE_PATH=../spectre SPECTRE_LEDGER_PATH=../spectre_ledger mix test
```

Without those variables, even when sibling directories exist, Mix keeps the
declared Spectre `~> 0.4.0` and Ledger `~> 0.1.0` requirements. Those
requirements do not claim that these versions are published; use the matching overrides
above or the README Git dependencies while developing this branch.

Lab tests require no PostgreSQL service, Ecto Repo, Ecto
SQL, or Postgrex dependency.

The source-release gates are:

```console
mix format --check-formatted
mix compile --warnings-as-errors
mix test --cover
mix credo --all
mix docs --warnings-as-errors
mix dialyzer
```

CI checks out the matching core and Ledger branches and selects them through the
same explicit overrides. The normal manifest has no required Git dependency;
package publication remains a separate owner operation, in dependency order.
