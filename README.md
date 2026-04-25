# tidewave_gleam

[![Package Version](https://img.shields.io/hexpm/v/tidewave_gleam)](https://hex.pm/packages/tidewave_gleam)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/tidewave_gleam/)

Tidewave dev-tooling adapter for Gleam web apps. Equivalent to
[`tidewave_phoenix`](https://github.com/tidewave-ai/tidewave_phoenix) for
Phoenix and [`@tidewave/next`](https://github.com/tidewave-ai/tidewave-next)
for Next.js.

The adapter starts a small `mist` HTTP server alongside your app and exposes
the same `/tidewave/*` endpoints the Phoenix package serves: `GET /tidewave/`
(client shell), `GET /tidewave/config` (project metadata), and
`POST /tidewave/mcp` (Model Context Protocol over JSON-RPC). The Tidewave
desktop app discovers and connects to this endpoint just as it would for a
Phoenix app.

## Status

Early — the protocol layer, BEAM introspection tools, IP and Origin gates,
and the HTTP server are wired up and unit-tested. End-to-end verification
with the Tidewave desktop app and Hex publishing are tracked separately.

## Install

```sh
gleam add tidewave_gleam
```

## Usage

```gleam
import gleam/erlang/process
import tidewave_gleam

pub fn main() {
  let cfg =
    tidewave_gleam.config(team_id: "jereco", team_token: "secret")
    |> tidewave_gleam.with_project_name("perch")
    |> tidewave_gleam.with_port(4350)

  let assert Ok(_) = tidewave_gleam.start(cfg)

  // ... start your wisp/mist app on its own port ...

  process.sleep_forever()
}
```

The adapter binds on its own port (default `4350`) so it never conflicts
with the wisp/mist server hosting your app. Point the Tidewave desktop app
at `http://localhost:4350/tidewave/`.

### Remote access

By default only loopback (`127.0.0.0/8`, `::1`, `::ffff:127.x.x.x`) clients
can reach the adapter. To allow remote access (e.g. for a dev box behind
Tailscale):

```gleam
let cfg =
  tidewave_gleam.config(team_id: ..., team_token: ...)
  |> tidewave_gleam.with_allow_remote_access(True)
```

The `Origin` header check still rejects browser-initiated calls to
`/tidewave/config` and `/tidewave/mcp` to defeat CSRF.

## Built-in MCP tools

| Tool name          | What it returns                                                    |
| ------------------ | ------------------------------------------------------------------ |
| `list_processes`   | All BEAM processes — PID, registered name, current function, queue, memory, status |
| `list_ets_tables`  | All ETS tables — name, type, size, memory, owner PID               |
| `list_modules`     | All loaded modules with export counts                              |
| `project_info`     | Framework, runtime, adapter metadata                               |

`tools/list` and `tools/call` follow the standard MCP shape, so any MCP
client (not just the Tidewave desktop app) can drive the server.

## Development

```sh
gleam test
gleam build
```

The Erlang FFI shim lives in `src/tidewave_gleam_ffi.erl` and is compiled
together with the Gleam sources.

## License

Apache-2.0
