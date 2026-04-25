import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/json.{type Json}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result

/// JSON-RPC 2.0 standard error codes.
pub const parse_error: Int = -32_700

pub const invalid_request: Int = -32_600

pub const method_not_found: Int = -32_601

pub const invalid_params: Int = -32_602

pub const internal_error: Int = -32_603

/// A JSON-RPC `id` is either a string, integer, or null.
/// Notifications carry no id at all.
pub type Id {
  StringId(String)
  IntId(Int)
  NullId
}

pub type Request {
  Request(id: Option(Id), method: String, params: Option(Dynamic))
}

pub type Response {
  Result(id: Id, result: Json)
  Error(id: Id, code: Int, message: String, data: Option(Json))
}

/// Decode a JSON-RPC request. Notifications have no `id`; calls have one.
pub fn parse_request(body: String) -> Result(Request, String) {
  let id_decoder =
    decode.one_of(decode.string |> decode.map(StringId), or: [
      decode.int |> decode.map(IntId),
    ])

  let request_decoder = {
    use method <- decode.field("method", decode.string)
    use id <- decode.optional_field("id", None, decode.optional(id_decoder))
    use params <- decode.optional_field(
      "params",
      None,
      decode.optional(decode.dynamic),
    )
    decode.success(Request(id:, method:, params:))
  }

  json.parse(body, request_decoder)
  |> result.map_error(fn(_) { "invalid JSON-RPC request" })
}

pub fn id_to_json(id: Id) -> Json {
  case id {
    StringId(s) -> json.string(s)
    IntId(n) -> json.int(n)
    NullId -> json.null()
  }
}

pub fn response_to_json(response: Response) -> Json {
  case response {
    Result(id, result) ->
      json.object([
        #("jsonrpc", json.string("2.0")),
        #("id", id_to_json(id)),
        #("result", result),
      ])
    Error(id, code, message, data) -> {
      let error_fields = [
        #("code", json.int(code)),
        #("message", json.string(message)),
      ]
      let error_fields = case data {
        Some(d) -> list.append(error_fields, [#("data", d)])
        None -> error_fields
      }
      json.object([
        #("jsonrpc", json.string("2.0")),
        #("id", id_to_json(id)),
        #("error", json.object(error_fields)),
      ])
    }
  }
}

pub fn ok(id: Id, result: Json) -> Response {
  Result(id:, result:)
}

pub fn err(id: Id, code: Int, message: String) -> Response {
  Error(id:, code:, message:, data: None)
}

/// Build the MCP `initialize` response. The desktop client expects a
/// `protocolVersion`, declared `capabilities`, and `serverInfo`.
pub fn initialize_result(
  protocol_version protocol_version: String,
  server_name server_name: String,
  server_version server_version: String,
) -> Json {
  json.object([
    #("protocolVersion", json.string(protocol_version)),
    #(
      "capabilities",
      json.object([
        #("tools", json.object([])),
        #("logging", json.object([])),
      ]),
    ),
    #(
      "serverInfo",
      json.object([
        #("name", json.string(server_name)),
        #("version", json.string(server_version)),
      ]),
    ),
  ])
}

/// Build a `tools/call` result envelope from a textual response.
pub fn text_content(text: String, is_error is_error: Bool) -> Json {
  json.object([
    #(
      "content",
      json.array(
        [json.object([#("type", json.string("text")), #("text", json.string(text))])],
        of: fn(x) { x },
      ),
    ),
    #("isError", json.bool(is_error)),
  ])
}
