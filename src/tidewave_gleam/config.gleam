/// Runtime configuration for the Tidewave adapter.
///
/// The adapter listens on `port`, accepts requests at the `/tidewave/...`
/// prefix (matching the Phoenix package), and gates remote (non-loopback)
/// access on `allow_remote_access`.
pub type Config {
  Config(
    team_id: String,
    team_token: String,
    allow_remote_access: Bool,
    port: Int,
    project_name: String,
  )
}

pub const default_port: Int = 4350

pub const protocol_version: String = "2024-11-05"

pub const server_name: String = "tidewave-gleam"

pub const server_version: String = "0.1.0"

pub fn new(
  team_id team_id: String,
  team_token team_token: String,
) -> Config {
  Config(
    team_id: team_id,
    team_token: team_token,
    allow_remote_access: False,
    port: default_port,
    project_name: "gleam-app",
  )
}

pub fn with_allow_remote_access(config: Config, allow: Bool) -> Config {
  Config(..config, allow_remote_access: allow)
}

pub fn with_port(config: Config, port: Int) -> Config {
  Config(..config, port: port)
}

pub fn with_project_name(config: Config, name: String) -> Config {
  Config(..config, project_name: name)
}
