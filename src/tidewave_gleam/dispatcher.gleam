import gleam/json.{type Json}
import gleam/option.{None, Some}
import tidewave_gleam/config as cfg
import tidewave_gleam/protocol.{type Id, type Request, type Response}
import tidewave_gleam/tools.{type Tool}

pub type Config =
  cfg.Config

/// Outcome of handling a JSON-RPC message:
///
/// - `Reply` — synchronous response to send back
/// - `Silent` — notification (no `id`), no response
pub type Outcome {
  Reply(Response)
  Silent
}

pub fn handle(
  request: Request,
  config: Config,
  tools tool_list: List(Tool),
) -> Outcome {
  let _ = config
  case request.id, request.method {
    None, _ -> Silent
    Some(id), method -> Reply(handle_call(id, method, request, tool_list))
  }
}

fn handle_call(
  id: Id,
  method: String,
  request: Request,
  tool_list: List(Tool),
) -> Response {
  case method {
    "initialize" ->
      protocol.ok(
        id,
        protocol.initialize_result(
          protocol_version: cfg.protocol_version,
          server_name: cfg.server_name,
          server_version: cfg.server_version,
        ),
      )

    "ping" -> protocol.ok(id, json.object([]))

    "tools/list" ->
      protocol.ok(id, json.object([#("tools", tools.descriptors_to_json(tool_list))]))

    "tools/call" -> handle_tools_call(id, request, tool_list)

    "prompts/list" ->
      protocol.ok(id, json.object([#("prompts", json.preprocessed_array([]))]))

    "resources/list" ->
      protocol.ok(id, json.object([#("resources", json.preprocessed_array([]))]))

    "resources/templates/list" ->
      protocol.ok(
        id,
        json.object([#("resourceTemplates", json.preprocessed_array([]))]),
      )

    other -> protocol.err(id, protocol.method_not_found, "unknown method: " <> other)
  }
}

fn handle_tools_call(
  id: Id,
  request: Request,
  tool_list: List(Tool),
) -> Response {
  case tools.parse_call_params(request.params) {
    Error(reason) -> protocol.err(id, protocol.invalid_params, reason)
    Ok(#(name, arguments)) ->
      case tools.find(tool_list, name) {
        Error(_) ->
          protocol.err(id, protocol.method_not_found, "tool not found: " <> name)
        Ok(tool) -> {
          let result = tools.call(tool, arguments)
          protocol.ok(
            id,
            protocol.text_content(result.text, is_error: result.is_error),
          )
        }
      }
  }
}

/// Response for the GET `/config` endpoint: project metadata + framework + team.
pub fn config_payload(config: Config) -> Json {
  json.object([
    #("project_name", json.string(config.project_name)),
    #("framework_type", json.string("gleam")),
    #("tidewave_version", json.string(cfg.server_version)),
    #(
      "team",
      json.object([
        #("id", json.string(config.team_id)),
      ]),
    ),
  ])
}

/// HTML shell served at GET `/`. The Tidewave desktop client normally injects
/// its own UI, so we just return a minimal page describing the adapter.
pub fn shell_html(config: Config) -> String {
  "<!doctype html><html><head><title>tidewave_gleam</title></head><body>"
  <> "<h1>tidewave_gleam</h1>"
  <> "<p>project: <code>"
  <> config.project_name
  <> "</code></p>"
  <> "<p>Connect via the Tidewave desktop app — the MCP endpoint is at "
  <> "<code>/tidewave/mcp</code>.</p>"
  <> "</body></html>"
}

/// True if the team token presented matches the configured token.
/// Empty configured token means "no token gating" (loopback-only mode).
pub fn team_token_ok(config: Config, presented: String) -> Bool {
  case config.team_token {
    "" -> True
    expected -> constant_time_eq(presented, expected)
  }
}

@external(erlang, "tidewave_gleam_ffi", "constant_time_eq")
fn constant_time_eq(a: String, b: String) -> Bool
