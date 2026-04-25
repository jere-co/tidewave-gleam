import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import tidewave_gleam/tools

pub fn builtin_has_core_tools_test() {
  let names = list.map(tools.builtin(), fn(t) { t.name })
  assert list.contains(names, "list_processes")
  assert list.contains(names, "list_ets_tables")
  assert list.contains(names, "list_modules")
  assert list.contains(names, "project_info")
}

pub fn find_tool_by_name_test() {
  let assert Ok(tool) = tools.find(tools.builtin(), "project_info")
  assert tool.name == "project_info"
}

pub fn find_returns_error_for_unknown_test() {
  assert tools.find(tools.builtin(), "missing") == Error(Nil)
}

pub fn project_info_call_returns_text_test() {
  let assert Ok(tool) = tools.find(tools.builtin(), "project_info")
  let result = tools.call(tool, None)
  assert result.is_error == False
  assert string.contains(result.text, "framework: gleam")
}

pub fn descriptors_to_json_includes_name_test() {
  let s = json.to_string(tools.descriptors_to_json(tools.builtin()))
  assert string.contains(s, "\"name\":\"project_info\"")
  assert string.contains(s, "\"inputSchema\":")
}

pub fn parse_call_params_missing_returns_error_test() {
  assert tools.parse_call_params(None) == Error("missing params")
}

pub fn parse_call_params_with_name_only_test() {
  let raw = "{\"name\":\"list_modules\"}"
  let assert Ok(dyn) = json.parse(raw, decode.dynamic)
  let assert Ok(#(name, args)) = tools.parse_call_params(Some(dyn))
  assert name == "list_modules"
  assert args == None
}

pub fn parse_call_params_with_arguments_test() {
  let raw = "{\"name\":\"x\",\"arguments\":{\"k\":\"v\"}}"
  let assert Ok(dyn) = json.parse(raw, decode.dynamic)
  let assert Ok(#(name, args)) = tools.parse_call_params(Some(dyn))
  assert name == "x"
  case args {
    Some(_) -> Nil
    None -> panic as "expected arguments"
  }
}

pub fn parse_call_params_invalid_returns_error_test() {
  let raw = "{\"foo\":\"bar\"}"
  let assert Ok(dyn) = json.parse(raw, decode.dynamic)
  assert tools.parse_call_params(Some(dyn))
    == Error("invalid tools/call params")
}
