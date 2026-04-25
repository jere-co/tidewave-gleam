import gleam/json
import gleam/option.{None, Some}
import tidewave_gleam/protocol

pub fn parse_request_with_int_id_test() {
  let body = "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"ping\"}"
  let assert Ok(req) = protocol.parse_request(body)
  assert req.method == "ping"
  assert req.id == Some(protocol.IntId(1))
  assert req.params == None
}

pub fn parse_request_with_string_id_test() {
  let body = "{\"jsonrpc\":\"2.0\",\"id\":\"abc\",\"method\":\"initialize\"}"
  let assert Ok(req) = protocol.parse_request(body)
  assert req.id == Some(protocol.StringId("abc"))
}

pub fn parse_notification_has_no_id_test() {
  let body = "{\"jsonrpc\":\"2.0\",\"method\":\"notifications/initialized\"}"
  let assert Ok(req) = protocol.parse_request(body)
  assert req.id == None
  assert req.method == "notifications/initialized"
}

pub fn parse_request_with_params_test() {
  let body =
    "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\",\"params\":{\"name\":\"x\"}}"
  let assert Ok(req) = protocol.parse_request(body)
  case req.params {
    Some(_) -> Nil
    None -> panic as "expected params"
  }
}

pub fn parse_invalid_json_returns_error_test() {
  let assert Error(_) = protocol.parse_request("not json")
}

pub fn ok_response_serializes_test() {
  let response = protocol.ok(protocol.IntId(7), json.string("pong"))
  let serialized = json.to_string(protocol.response_to_json(response))
  assert serialized == "{\"jsonrpc\":\"2.0\",\"id\":7,\"result\":\"pong\"}"
}

pub fn err_response_serializes_test() {
  let response =
    protocol.err(protocol.StringId("a"), protocol.method_not_found, "nope")
  let serialized = json.to_string(protocol.response_to_json(response))
  assert serialized
    == "{\"jsonrpc\":\"2.0\",\"id\":\"a\",\"error\":{\"code\":-32601,\"message\":\"nope\"}}"
}

pub fn null_id_response_serializes_test() {
  let response = protocol.ok(protocol.NullId, json.object([]))
  let serialized = json.to_string(protocol.response_to_json(response))
  assert serialized == "{\"jsonrpc\":\"2.0\",\"id\":null,\"result\":{}}"
}

pub fn initialize_result_includes_capabilities_test() {
  let result =
    protocol.initialize_result(
      protocol_version: "2024-11-05",
      server_name: "tidewave-gleam",
      server_version: "0.1.0",
    )
  let s = json.to_string(result)
  assert s
    == "{\"protocolVersion\":\"2024-11-05\",\"capabilities\":{\"tools\":{},\"logging\":{}},\"serverInfo\":{\"name\":\"tidewave-gleam\",\"version\":\"0.1.0\"}}"
}

pub fn text_content_wraps_text_test() {
  let result = protocol.text_content("hello", is_error: False)
  let s = json.to_string(result)
  assert s
    == "{\"content\":[{\"type\":\"text\",\"text\":\"hello\"}],\"isError\":false}"
}

pub fn text_content_marks_error_test() {
  let result = protocol.text_content("boom", is_error: True)
  let s = json.to_string(result)
  assert s
    == "{\"content\":[{\"type\":\"text\",\"text\":\"boom\"}],\"isError\":true}"
}
