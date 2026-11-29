# Spectre Lab public API — 0.1.1

[Current README](../README.md) · [AgentServer 0.4](SPECTRE_0_4.md) · [Migration](MIGRATING_TO_0_4.md)

This file is the normative public API manifest for Spectre Lab `0.1.1`, which
targets Spectre `~> 0.5.0` and Spectre Ledger `~> 0.1.0`. Mix pins the tested
Ledger revision from GitHub. Compatibility
guarantees apply only to the modules and callables listed below. Anything
absent from this manifest is an implementation detail, even when exported by
the BEAM or visible in generated documentation.

Default arguments are expanded into every callable arity. For listed modules,
documented types and documented struct fields are also public. A module with no
callable row exposes only its documented module, type, struct, Mix task, or
behaviour-adapter contract.

`test/public_api_manifest_test.exs` parses this manifest after a clean compile
and verifies every declared module, function, and macro against the
application's compiled BEAM surface.

## AgentServer inspection contract

The generated `lab/3` helper belongs to the Server, not to this facade. Its logical
checkpoint form reads only the current Server snapshot inside its worker. The
original summary is unchanged; explicit operational and interaction forms use
the core's versioned, redacted diagnostic projections. They do not restore a
process, return saved payloads, inspect sibling Activities or grant GAM access.
`tools/1` registers this contract through the Stack.

The facade's `inspect/3` and `trace/3` delegate directly to the core's authorized
developer APIs, preserving the actual caller. Coverage metadata identifies
retained facts and missing history. See [the helper guide](SPECTRE_0_4.md).

## Manifest

- `Mix.Tasks.SpectreLab.Doctor`
- `Mix.Tasks.SpectreLab.Gen.Test`
- `Spectre.Lab`
  - functions: `inspect/2`, `inspect/3`, `trace/2`, `trace/3`, `version/0`
- `Spectre.Lab.Doctor`
  - functions: `run/0`, `run/1`, `contract_version/0`
- `Spectre.Lab.Doctor.Report`
  - functions: `to_map/1`, `format/1`, `format/2`, `acceptable?/1`, `acceptable?/2`
- `Spectre.Lab.Fault.Controller`
  - functions: `start_link/0`, `start_link/1`, `next/2`, `snapshot/1`
- `Spectre.Lab.IOFuse`
  - functions: `start_link/0`, `start_link/1`, `open/1`, `close/1`, `snapshot/1`, `dispatch/2`
- `Spectre.Lab.Inference.StreamAdapter`
- `Spectre.Lab.Inference.StreamScript`
  - functions: `new/1`, `new!/1`, `text/1`, `text/2`, `text!/1`, `text!/2`, `conformance_messages/2`
- `Spectre.Lab.Sandbox`
  - functions: `start_link/0`, `start_link/1`, `start_child/2`, `terminate_child/2`, `children/1`
- `Spectre.Lab.TestCase`
  - functions: `start_lab_child/2`, `start_fault_controller/1`, `start_fault_controller/2`, `assert_no_live_io/2`
  - macros: `__using__/1`

## Contract boundaries

Lab inspects AgentServer through the authorized Spectre developer API.
The I/O fuse gates calls explicitly routed through `dispatch/2`.
The virtual stream adapter implements the existing core adapter behaviour and
delivers finite caller-owned fixtures through the real session mailbox. It
does not call a model, emulate a provider transport beyond the declared
script, or turn fixture delivery into a deterministic replay claim.
