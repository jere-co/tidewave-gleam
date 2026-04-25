//// Tidewave adapter for Gleam web apps.
////
//// Add `tidewave_gleam.start(...)` to your `main()` and the Tidewave desktop
//// app can connect to your running BEAM node. The adapter listens on its own
//// mist port (default `4350`) and exposes the same `/tidewave/*` endpoints
//// the Phoenix package serves: `/tidewave/`, `/tidewave/config`, and
//// `/tidewave/mcp`.

import gleam/erlang/process.{type Pid}
import tidewave_gleam/config as cfg
import tidewave_gleam/server
import tidewave_gleam/tools

pub type Config =
  cfg.Config

/// Build a default-port, loopback-only `Config`.
pub fn config(team_id team_id: String, team_token team_token: String) -> Config {
  cfg.new(team_id: team_id, team_token: team_token)
}

pub fn with_allow_remote_access(c: Config, allow: Bool) -> Config {
  cfg.with_allow_remote_access(c, allow)
}

pub fn with_port(c: Config, port: Int) -> Config {
  cfg.with_port(c, port)
}

pub fn with_project_name(c: Config, name: String) -> Config {
  cfg.with_project_name(c, name)
}

/// Start the Tidewave adapter. Returns the supervising `Pid` on success.
///
/// ```gleam
/// import tidewave_gleam
///
/// pub fn main() {
///   let cfg =
///     tidewave_gleam.config(team_id: "jereco", team_token: "secret")
///     |> tidewave_gleam.with_project_name("perch")
///     |> tidewave_gleam.with_port(4350)
///   let assert Ok(_) = tidewave_gleam.start(cfg)
///   // ... rest of your app
/// }
/// ```
pub fn start(config: Config) -> Result(Pid, String) {
  server.start(config, tools.builtin())
}
