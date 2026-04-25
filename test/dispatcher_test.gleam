import gleam/dynamic/decode
import gleam/json
import gleam/option.{None, Some}
import gleam/string
import tidewave_gleam/config as cfg
import tidewave_gleam/dispatcher
import tidewave_gleam/protocol
import tidewave_gleam/tools

fn config() -> cfg.Config {
  cfg.new(team_id: "jereco", team_token: "secret")
  |> cfg.with_project_name("perch")
}

pub fn handle_initialize_test() {
  let req =
    protocol.Request(id: Some(protocol.IntId(1)), method: "initialize", params: None)
  let outcome = dispatcher.handle(req, config(), tools: tools.builtin())
  let assert dispatcher.Reply(response) = outcome
  let s = json.to_string(protocol.response_to_json(response))
  assert string.contains(s, "\"protocolVersion\":\"2024-11-05\"")
  assert string.contains(s, "\"name\":\"tidewave-gleam\"")
}

pub fn handle_ping_test() {
  let req =
    protocol.Request(id: Some(protocol.IntId(2)), method: "ping", params: None)
  let assert dispatcher.Reply(response) =
    dispatcher.handle(req, config(), tools: tools.builtin())
  let s = json.to_string(protocol.response_to_json(response))
  assert s == "{\"jsonrpc\":\"2.0\",\"id\":2,\"result\":{}}"
}

pub fn handle_notification_is_silent_test() {
  let req =
    protocol.Request(id: None, method: "notifications/initialized", params: None)
  let outcome = dispatcher.handle(req, config(), tools: tools.builtin())
  assert outcome == dispatcher.Silent
}

pub fn handle_tools_list_returns_array_test() {
  let req =
    protocol.Request(id: Some(protocol.IntId(3)), method: "tools/list", params: None)
  let assert dispatcher.Reply(response) =
    dispatcher.handle(req, config(), tools: tools.builtin())
  let s = json.to_string(protocol.response_to_json(response))
  assert string.contains(s, "\"tools\":[")
  assert string.contains(s, "\"name\":\"project_info\"")
}

pub fn handle_tools_call_invokes_callback_test() {
  let raw_params = "{\"name\":\"project_info\"}"
  let assert Ok(params) = json.parse(raw_params, decode.dynamic)
  let req =
    protocol.Request(
      id: Some(protocol.IntId(4)),
      method: "tools/call",
      params: Some(params),
    )
  let assert dispatcher.Reply(response) =
    dispatcher.handle(req, config(), tools: tools.builtin())
  let s = json.to_string(protocol.response_to_json(response))
  assert string.contains(s, "\"isError\":false")
  assert string.contains(s, "framework: gleam")
}

pub fn handle_tools_call_unknown_tool_returns_error_test() {
  let raw_params = "{\"name\":\"nope\"}"
  let assert Ok(params) = json.parse(raw_params, decode.dynamic)
  let req =
    protocol.Request(
      id: Some(protocol.IntId(5)),
      method: "tools/call",
      params: Some(params),
    )
  let assert dispatcher.Reply(response) =
    dispatcher.handle(req, config(), tools: tools.builtin())
  let s = json.to_string(protocol.response_to_json(response))
  assert string.contains(s, "\"code\":-32601")
  assert string.contains(s, "tool not found: nope")
}

pub fn handle_unknown_method_returns_error_test() {
  let req =
    protocol.Request(
      id: Some(protocol.IntId(6)),
      method: "unknown",
      params: None,
    )
  let assert dispatcher.Reply(response) =
    dispatcher.handle(req, config(), tools: tools.builtin())
  let s = json.to_string(protocol.response_to_json(response))
  assert string.contains(s, "\"code\":-32601")
  assert string.contains(s, "unknown method: unknown")
}

pub fn handle_prompts_resources_list_test() {
  let req =
    protocol.Request(
      id: Some(protocol.IntId(7)),
      method: "prompts/list",
      params: None,
    )
  let assert dispatcher.Reply(response) =
    dispatcher.handle(req, config(), tools: tools.builtin())
  let s = json.to_string(protocol.response_to_json(response))
  assert string.contains(s, "\"prompts\":[]")
}

pub fn config_payload_contains_project_test() {
  let s = json.to_string(dispatcher.config_payload(config()))
  assert string.contains(s, "\"project_name\":\"perch\"")
  assert string.contains(s, "\"framework_type\":\"gleam\"")
  assert string.contains(s, "\"id\":\"jereco\"")
}

pub fn shell_html_mentions_project_test() {
  let html = dispatcher.shell_html(config())
  assert string.contains(html, "perch")
  assert string.contains(html, "/tidewave/mcp")
}

pub fn team_token_ok_when_empty_test() {
  let c = cfg.new(team_id: "x", team_token: "")
  assert dispatcher.team_token_ok(c, "anything") == True
}

pub fn team_token_ok_matching_test() {
  let c = cfg.new(team_id: "x", team_token: "secret")
  assert dispatcher.team_token_ok(c, "secret") == True
}

pub fn team_token_ok_mismatching_test() {
  let c = cfg.new(team_id: "x", team_token: "secret")
  assert dispatcher.team_token_ok(c, "wrong") == False
  assert dispatcher.team_token_ok(c, "") == False
}
