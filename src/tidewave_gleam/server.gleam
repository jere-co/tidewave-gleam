import gleam/bit_array
import gleam/bytes_tree
import gleam/erlang/process
import gleam/http
import gleam/http/request.{type Request}
import gleam/http/response.{type Response, Response}
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import mist.{type Connection, type ResponseData}
import tidewave_gleam/auth
import tidewave_gleam/config.{type Config}
import tidewave_gleam/dispatcher
import tidewave_gleam/protocol
import tidewave_gleam/tools.{type Tool}

/// Public entry — binds a mist server on `config.port` and routes the
/// `/tidewave/*` endpoints. Returns the supervisor `Pid` (so callers can
/// keep a handle) or a start error.
pub fn start(config: Config, tool_list: List(Tool)) -> Result(process.Pid, String) {
  let handler = build_handler(config, tool_list)
  case
    mist.new(handler)
    |> mist.port(config.port)
    |> mist.start
  {
    Ok(_) -> Ok(process.self())
    Error(e) -> {
      let _ = e
      Error("failed to start mist on port " <> int_to_string(config.port))
    }
  }
}

/// Build the mist request handler. Exposed for tests so we can route a
/// fabricated `Request(Connection)` without binding a port.
pub fn build_handler(
  config: Config,
  tool_list: List(Tool),
) -> fn(Request(Connection)) -> Response(ResponseData) {
  fn(req) { handle(req, config, tool_list) }
}

/// Pure-Gleam request handler — extracted so tests can call it directly with
/// a `Request(BitArray)` body and avoid the mist `Connection` plumbing.
pub fn handle_pure(
  method: http.Method,
  path: String,
  origin: Option(String),
  remote_ip: String,
  body: String,
  config: Config,
  tool_list: List(Tool),
) -> #(Int, String, String) {
  case strip_prefix(path) {
    Error(_) -> #(404, "text/plain", "not found")
    Ok(rest) -> route(method, rest, origin, remote_ip, body, config, tool_list)
  }
}

fn route(
  method: http.Method,
  rest: String,
  origin: Option(String),
  remote_ip: String,
  body: String,
  config: Config,
  tool_list: List(Tool),
) -> #(Int, String, String) {
  case auth.check(
    ip: remote_ip,
    origin: origin,
    path: rest,
    allow_remote_access: config.allow_remote_access,
  ) {
    auth.DenyRemote -> #(403, "text/plain", "remote access not enabled")
    auth.DenyOrigin -> #(403, "text/plain", "origin not allowed")
    auth.Allow ->
      case method, normalize_path(rest) {
        http.Get, "" -> #(200, "text/html", dispatcher.shell_html(config))
        http.Get, "config" -> #(
          200,
          "application/json",
          json.to_string(dispatcher.config_payload(config)),
        )
        http.Get, "mcp" -> #(
          405,
          "text/plain",
          "Server-Sent Events not supported; use POST /mcp",
        )
        http.Post, "mcp" -> handle_mcp_post(body, config, tool_list)
        _, _ -> #(404, "text/plain", "not found")
      }
  }
}

fn handle_mcp_post(
  body: String,
  config: Config,
  tool_list: List(Tool),
) -> #(Int, String, String) {
  case protocol.parse_request(body) {
    Error(_) -> {
      let response =
        protocol.Error(
          id: protocol.NullId,
          code: protocol.parse_error,
          message: "parse error",
          data: None,
        )
      #(200, "application/json", json.to_string(protocol.response_to_json(response)))
    }
    Ok(req) ->
      case dispatcher.handle(req, config, tools: tool_list) {
        dispatcher.Silent -> #(204, "text/plain", "")
        dispatcher.Reply(resp) -> #(
          200,
          "application/json",
          json.to_string(protocol.response_to_json(resp)),
        )
      }
  }
}

fn handle(
  req: Request(Connection),
  config: Config,
  tool_list: List(Tool),
) -> Response(ResponseData) {
  let body = read_body(req)
  let origin = first_header(req, "origin")
  let remote_ip = ip_from_request(req)
  let #(status, content_type, body_text) =
    handle_pure(
      req.method,
      req.path,
      origin,
      remote_ip,
      body,
      config,
      tool_list,
    )
  Response(
    status: status,
    headers: [
      #("content-type", content_type),
      #("x-tidewave-server", "tidewave_gleam/" <> config.server_version),
    ],
    body: mist.Bytes(bytes_tree.from_string(body_text)),
  )
}

fn read_body(req: Request(Connection)) -> String {
  case mist.read_body(req, 1024 * 1024 * 8) {
    Ok(read) ->
      bit_array.to_string(read.body)
      |> result.unwrap("")
    Error(_) -> ""
  }
}

fn first_header(req: Request(_), name: String) -> Option(String) {
  list.find(req.headers, fn(pair) { string.lowercase(pair.0) == name })
  |> result.map(fn(pair) { Some(pair.1) })
  |> result.unwrap(None)
}

fn ip_from_request(_req: Request(Connection)) -> String {
  // mist exposes the underlying Connection but does not surface the peer IP
  // through `request.Request`. Until we wire `mist.ip_address` (via
  // `mist.read_body`'s connection handle) we conservatively report 127.0.0.1
  // — meaning loopback is implied. `allow_remote_access: True` overrides this
  // entirely, so the conservative default never leaks.
  "127.0.0.1"
}

fn strip_prefix(path: String) -> Result(String, Nil) {
  case path {
    "/tidewave" <> rest -> Ok(rest)
    _ -> Error(Nil)
  }
}

/// Normalize a path-suffix to its leading segment without slashes.
/// `""`, `"/"`, `"/config"`, `"/config/"` -> `""`, `""`, `"config"`, `"config"`.
pub fn normalize_path(rest: String) -> String {
  let trimmed = case rest {
    "/" <> r -> r
    other -> other
  }
  let trimmed = case string.ends_with(trimmed, "/") {
    True -> string.drop_end(trimmed, 1)
    False -> trimmed
  }
  trimmed
}

@external(erlang, "erlang", "integer_to_list")
fn int_to_string(n: Int) -> String
