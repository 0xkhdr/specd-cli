# specd

specd is a local, spec-driven coding harness. You describe a change in
Markdown, a human approves the plan, and an agent implements one declared task
at a time. The binary enforces lifecycle, scope, evidence, and completion
instead of relying on an agent to remember the process.

> The agent reasons. The harness enforces.

One Go static binary. Standard library only. No runtime dependencies, LLM
calls, network calls, daemon, or telemetry in the deterministic pipeline.

## Project status

specd remains a young `0.x` project. The base loop
is proven end to end on linux/amd64. On linux/arm64, macOS, and Windows the
suite and all fourteen release journeys are green and gate every release, but
no change has been driven through the loop by hand there. The production
profile is experimental. Core growth paths have dated
[scale observations](release/scale.md), including a readiness wall at 10,000
tasks; long-lived changes are not yet proven.
Contention between concurrent callers against one root is proven — one caller
wins a contested transition, losers fail closed, and the shared history ledger
replays clean — but driving the loop end to end from two callers at once is
still not claimed.

Before production use, read the exact [release boundary](release/release-decision.md)
and [security model](SECURITY.md). Host assurance is `advisory` unless the host
provides containment: specd detects out-of-scope writes but does not sandbox the
process that made them.

These levels come from the typed maturity registry described in
[Architecture](ARCHITECTURE.md#3-one-owner-rules), are projected by
`report --kind status`, and are checked against this summary by release
qualification.

## Install

One command installs or updates specd to the latest release. No Go toolchain,
no shell profile edit:

```bash
curl -fsSL https://raw.githubusercontent.com/0xkhdr/specd-cli/main/install.sh | sh
```

It downloads the published binary for your platform, verifies it against the
release `SHA256SUMS`, and installs it as `specd` into `/usr/local/bin` when that
is writable (or `sudo` is passwordless), otherwise `~/.local/bin`. Re-run it to
update. `SPECD_BIN_DIR` chooses the directory and `SPECD_VERSION` pins a tag:

```bash
curl -fsSL https://raw.githubusercontent.com/0xkhdr/specd-cli/main/install.sh | SPECD_VERSION=0.6.0 sh
```

`/usr/local/bin` is on the default `PATH` of a non-interactive shell, so an
agent host finds `specd` there with no configuration. `~/.local/bin` is only
searched if a shell profile added it; the script says so if it lands there.
Linux and macOS on amd64 and arm64. On Windows, download the binary from the
[releases page](https://github.com/0xkhdr/specd-cli/releases).

### With a Go toolchain

Requires Go 1.26 or newer:

```bash
GOBIN="$HOME/.local/bin" go install github.com/0xkhdr/specd-cli/cmd/specd@latest
specd --version
```

`GOBIN` puts the binary in `~/.local/bin`, which is already on `PATH` in most
default shell profiles. Without it, `go install` writes to
`$(go env GOPATH)/bin`, which usually is not; if `specd --version` reports
`command not found`, add that directory yourself:

```bash
export PATH="$PATH:$(go env GOPATH)/bin"
```

A coding agent that was already running when you installed will still report
`command not found`: agent hosts snapshot `PATH` at launch. Restart the agent.

Or build this checkout:

```bash
go build -o specd ./cmd/specd
./specd --version
```

Tagged releases also publish a binary for linux/amd64, linux/arm64,
darwin/arm64, darwin/amd64, and windows/amd64, with checksums and build
provenance:

```bash
sha256sum -c SHA256SUMS --ignore-missing
gh attestation verify specd_linux_amd64 --repo 0xkhdr/specd-cli
```

## How it works

```text
init → new → author proposal/delta/design/tasks → check → human approve
→ next → context → start → edit declared files → verify → complete
→ human sync → archive
```

`approve` and `sync` require a human at a controlling terminal. A passing
`verify` records evidence; it does not complete the task. `complete` consumes
applicable evidence at the current Git HEAD.

Start a change:

```bash
specd init
specd new add-dark-mode --capability interface
# Author the files under .specd/changes/add-dark-mode/.
specd check add-dark-mode
```

The next action is always printed in the result. Follow the complete,
reproducible walkthrough in [Getting started](docs/getting-started.md).

## Documentation

Use the [documentation map](docs/README.md) to choose a path:

- evaluate and adopt specd;
- run the task loop;
- integrate an AI agent;
- troubleshoot a refusal;
- contribute to the codebase.

Exact commands, flags, lifecycle constraints, and exits live in the generated
[operation reference](docs/operations.md). It is built from the same registry
as `specd --help`.

## Guarantees

- Human approval and accepted-truth synchronization have no agent bypass.
- Evidence is bound to the change, task, attempt, command, approval, revision,
  and current Git HEAD.
- Declared file scope is validated, including Git-ignored files.
- Managed state writes are atomic and revision-guarded.
- Stale, corrupt, ambiguous, or unauthorized state fails closed.
- Every refusal returns one legal next action.

These are validation guarantees, not process containment. See the
[release decision](release/release-decision.md) for the evidence supporting
each claim.

## Contributing

Read [AGENTS.md](AGENTS.md), [Architecture](ARCHITECTURE.md), and the
[contributor guide](docs/contributing.md) before changing the project. The full
handoff check is one command, and it is the local projection of
`.github/workflows/ci.yml`:

```bash
make ci
```

New runtime dependencies and unowned public surface fail the release gate.

## License

MIT. See [LICENSE](LICENSE).
