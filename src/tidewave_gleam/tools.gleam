import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/json.{type Json}
import gleam/list
import gleam/option.{type Option, None}
import gleam/result
import tidewave_gleam/beam

/// One MCP tool — a name, description, JSON Schema for inputs, and a
/// callback that produces a textual response.
pub type Tool {
  Tool(
    name: String,
    description: String,
    input_schema: Json,
    callback: fn(Option(Dynamic)) -> Result(String, String),
  )
}

pub type ToolResult {
  ToolResult(text: String, is_error: Bool)
}

pub fn builtin() -> List(Tool) {
  [
    list_processes_tool(),
    list_ets_tool(),
    list_modules_tool(),
    project_info_tool(),
  ]
}

pub fn find(tools: List(Tool), name: String) -> Result(Tool, Nil) {
  list.find(tools, fn(t) { t.name == name })
}

pub fn call(tool: Tool, arguments: Option(Dynamic)) -> ToolResult {
  case tool.callback(arguments) {
    Ok(text) -> ToolResult(text:, is_error: False)
    Error(reason) -> ToolResult(text: reason, is_error: True)
  }
}

pub fn descriptors_to_json(tools: List(Tool)) -> Json {
  json.preprocessed_array(
    list.map(tools, fn(t) {
      json.object([
        #("name", json.string(t.name)),
        #("description", json.string(t.description)),
        #("inputSchema", t.input_schema),
      ])
    }),
  )
}

fn empty_object_schema() -> Json {
  json.object([
    #("type", json.string("object")),
    #("properties", json.object([])),
    #("additionalProperties", json.bool(False)),
  ])
}

fn list_processes_tool() -> Tool {
  Tool(
    name: "list_processes",
    description: "List all BEAM processes with PID, name, current function, queue, memory, and status.",
    input_schema: empty_object_schema(),
    callback: fn(_args) {
      let processes = beam.list_processes()
      Ok(beam.format_processes(processes))
    },
  )
}

fn list_ets_tool() -> Tool {
  Tool(
    name: "list_ets_tables",
    description: "List all ETS tables with name, type, size, memory, and owning PID.",
    input_schema: empty_object_schema(),
    callback: fn(_args) {
      let tables = beam.list_ets_tables()
      Ok(beam.format_ets(tables))
    },
  )
}

fn list_modules_tool() -> Tool {
  Tool(
    name: "list_modules",
    description: "List all currently loaded Erlang/Gleam modules with export counts.",
    input_schema: empty_object_schema(),
    callback: fn(_args) {
      let modules = beam.list_modules()
      Ok(beam.format_modules(modules))
    },
  )
}

fn project_info_tool() -> Tool {
  Tool(
    name: "project_info",
    description: "Return basic project info: framework (gleam), runtime, and node name.",
    input_schema: empty_object_schema(),
    callback: fn(_args) {
      Ok(
        "framework: gleam\nruntime: BEAM (OTP)\nadapter: tidewave_gleam",
      )
    },
  )
}

/// Decode a `tools/call` params object: `{"name": String, "arguments": Map}`.
pub fn parse_call_params(
  params: Option(Dynamic),
) -> Result(#(String, Option(Dynamic)), String) {
  case params {
    None -> Error("missing params")
    option.Some(dyn) -> {
      let decoder = {
        use name <- decode.field("name", decode.string)
        use args <- decode.optional_field(
          "arguments",
          None,
          decode.optional(decode.dynamic),
        )
        decode.success(#(name, args))
      }
      decode.run(dyn, decoder)
      |> result.map_error(fn(_) { "invalid tools/call params" })
    }
  }
}
