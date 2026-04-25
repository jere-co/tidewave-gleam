import gleeunit
import tidewave_gleam
import tidewave_gleam/config as cfg

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn config_defaults_test() {
  let c = tidewave_gleam.config(team_id: "jereco", team_token: "secret")
  assert c.team_id == "jereco"
  assert c.team_token == "secret"
  assert c.allow_remote_access == False
  assert c.port == cfg.default_port
  assert c.project_name == "gleam-app"
}

pub fn config_with_overrides_test() {
  let c =
    tidewave_gleam.config(team_id: "jereco", team_token: "secret")
    |> tidewave_gleam.with_port(5000)
    |> tidewave_gleam.with_allow_remote_access(True)
    |> tidewave_gleam.with_project_name("perch")
  assert c.port == 5000
  assert c.allow_remote_access == True
  assert c.project_name == "perch"
}

pub fn server_constants_test() {
  assert cfg.server_name == "tidewave-gleam"
  assert cfg.protocol_version == "2024-11-05"
}
