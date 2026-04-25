import gleam/http
import gleam/option.{None, Some}
import gleam/string
import tidewave_gleam/config as cfg
import tidewave_gleam/server
import tidewave_gleam/tools

fn config() -> cfg.Config {
  cfg.new(team_id: "jereco", team_token: "secret")
  |> cfg.with_project_name("perch")
}

pub fn unknown_path_returns_404_test() {
  let #(status, _, _) =
    server.handle_pure(
      http.Get,
      "/somewhere",
      None,
      "127.0.0.1",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 404
}

pub fn root_returns_html_shell_test() {
  let #(status, ct, body) =
    server.handle_pure(
      http.Get,
      "/tidewave",
      None,
      "127.0.0.1",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 200
  assert ct == "text/html"
  assert string.contains(body, "tidewave_gleam")
}

pub fn root_with_trailing_slash_returns_html_test() {
  let #(status, _, _) =
    server.handle_pure(
      http.Get,
      "/tidewave/",
      None,
      "127.0.0.1",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 200
}

pub fn config_endpoint_returns_json_test() {
  let #(status, ct, body) =
    server.handle_pure(
      http.Get,
      "/tidewave/config",
      None,
      "127.0.0.1",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 200
  assert ct == "application/json"
  assert string.contains(body, "\"project_name\":\"perch\"")
}

pub fn config_blocks_origin_test() {
  let #(status, _, _) =
    server.handle_pure(
      http.Get,
      "/tidewave/config",
      Some("https://evil.example"),
      "127.0.0.1",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 403
}

pub fn config_blocks_remote_test() {
  let #(status, _, _) =
    server.handle_pure(
      http.Get,
      "/tidewave/config",
      None,
      "10.0.0.5",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 403
}

pub fn config_allows_remote_when_enabled_test() {
  let c = cfg.with_allow_remote_access(config(), True)
  let #(status, _, _) =
    server.handle_pure(
      http.Get,
      "/tidewave/config",
      None,
      "10.0.0.5",
      "",
      c,
      tools.builtin(),
    )
  assert status == 200
}

pub fn mcp_get_returns_405_test() {
  let #(status, _, body) =
    server.handle_pure(
      http.Get,
      "/tidewave/mcp",
      None,
      "127.0.0.1",
      "",
      config(),
      tools.builtin(),
    )
  assert status == 405
  assert string.contains(body, "POST /mcp")
}

pub fn mcp_post_ping_returns_pong_test() {
  let body = "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}"
  let #(status, ct, response_body) =
    server.handle_pure(
      http.Post,
      "/tidewave/mcp",
      None,
      "127.0.0.1",
      body,
      config(),
      tools.builtin(),
    )
  assert status == 200
  assert ct == "application/json"
  assert response_body == "{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{}}"
}

pub fn mcp_post_invalid_json_returns_parse_error_test() {
  let #(status, _, body) =
    server.handle_pure(
      http.Post,
      "/tidewave/mcp",
      None,
      "127.0.0.1",
      "not json",
      config(),
      tools.builtin(),
    )
  assert status == 200
  assert string.contains(body, "\"code\":-32700")
}

pub fn mcp_post_notification_returns_204_test() {
  let body = "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}"
  let #(status, _, response_body) =
    server.handle_pure(
      http.Post,
      "/tidewave/mcp",
      None,
      "127.0.0.1",
      body,
      config(),
      tools.builtin(),
    )
  assert status == 204
  assert response_body == ""
}

pub fn normalize_path_handles_variants_test() {
  assert server.normalize_path("") == ""
  assert server.normalize_path("/") == ""
  assert server.normalize_path("/config") == "config"
  assert server.normalize_path("/config/") == "config"
  assert server.normalize_path("config") == "config"
  assert server.normalize_path("/mcp") == "mcp"
}
