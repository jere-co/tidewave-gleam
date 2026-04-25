import gleam/dynamic.{type Dynamic}
import gleam/erlang/atom.{type Atom}
import gleam/erlang/process.{type Pid}
import gleam/int
import gleam/list
import gleam/string

/// Lightweight summary of a BEAM process — what the Tidewave UI lists.
pub type ProcessInfo {
  ProcessInfo(
    pid: String,
    registered_name: String,
    initial_call: String,
    current_function: String,
    message_queue_len: Int,
    memory: Int,
    status: String,
  )
}

pub type EtsTableInfo {
  EtsTableInfo(
    id: String,
    name: String,
    type_: String,
    size: Int,
    memory: Int,
    owner: String,
  )
}

pub type ModuleInfo {
  ModuleInfo(name: String, exports: Int)
}

pub fn list_processes() -> List(ProcessInfo) {
  ffi_processes()
  |> list.map(process_summary)
}

pub fn list_ets_tables() -> List(EtsTableInfo) {
  ffi_ets_all()
  |> list.map(ets_summary)
}

pub fn list_modules() -> List(ModuleInfo) {
  ffi_code_all_loaded()
  |> list.map(fn(pair) {
    let #(name, _path) = pair
    ModuleInfo(name: atom.to_string(name), exports: ffi_module_exports_count(name))
  })
}

fn process_summary(pid: Pid) -> ProcessInfo {
  let pid_str = pid_to_string(pid)
  ProcessInfo(
    pid: pid_str,
    registered_name: ffi_registered_name(pid),
    initial_call: ffi_initial_call(pid),
    current_function: ffi_current_function(pid),
    message_queue_len: ffi_message_queue_len(pid),
    memory: ffi_memory(pid),
    status: ffi_status(pid),
  )
}

fn ets_summary(table: Dynamic) -> EtsTableInfo {
  EtsTableInfo(
    id: ffi_ets_id(table),
    name: ffi_ets_name(table),
    type_: ffi_ets_type(table),
    size: ffi_ets_size(table),
    memory: ffi_ets_memory(table),
    owner: ffi_ets_owner(table),
  )
}

fn pid_to_string(pid: Pid) -> String {
  ffi_pid_to_list(pid)
}

@external(erlang, "erlang", "processes")
fn ffi_processes() -> List(Pid)

@external(erlang, "tidewave_gleam_ffi", "registered_name")
fn ffi_registered_name(pid: Pid) -> String

@external(erlang, "tidewave_gleam_ffi", "initial_call")
fn ffi_initial_call(pid: Pid) -> String

@external(erlang, "tidewave_gleam_ffi", "current_function")
fn ffi_current_function(pid: Pid) -> String

@external(erlang, "tidewave_gleam_ffi", "message_queue_len")
fn ffi_message_queue_len(pid: Pid) -> Int

@external(erlang, "tidewave_gleam_ffi", "memory")
fn ffi_memory(pid: Pid) -> Int

@external(erlang, "tidewave_gleam_ffi", "status")
fn ffi_status(pid: Pid) -> String

@external(erlang, "tidewave_gleam_ffi", "pid_to_list")
fn ffi_pid_to_list(pid: Pid) -> String

@external(erlang, "ets", "all")
fn ffi_ets_all() -> List(Dynamic)

@external(erlang, "tidewave_gleam_ffi", "ets_id")
fn ffi_ets_id(table: Dynamic) -> String

@external(erlang, "tidewave_gleam_ffi", "ets_name")
fn ffi_ets_name(table: Dynamic) -> String

@external(erlang, "tidewave_gleam_ffi", "ets_type")
fn ffi_ets_type(table: Dynamic) -> String

@external(erlang, "tidewave_gleam_ffi", "ets_size")
fn ffi_ets_size(table: Dynamic) -> Int

@external(erlang, "tidewave_gleam_ffi", "ets_memory")
fn ffi_ets_memory(table: Dynamic) -> Int

@external(erlang, "tidewave_gleam_ffi", "ets_owner")
fn ffi_ets_owner(table: Dynamic) -> String

@external(erlang, "tidewave_gleam_ffi", "all_loaded")
fn ffi_code_all_loaded() -> List(#(Atom, String))

@external(erlang, "tidewave_gleam_ffi", "module_exports_count")
fn ffi_module_exports_count(name: Atom) -> Int

/// Render a list of `ProcessInfo` records as a plain-text table for the
/// `tools/call` text response.
pub fn format_processes(processes: List(ProcessInfo)) -> String {
  let header =
    "PID                 NAME                 INITIAL_CALL                   QUEUE  MEMORY  STATUS\n"
  let rows =
    processes
    |> list.map(fn(p) {
      string.pad_end(p.pid, to: 20, with: " ")
      <> string.pad_end(p.registered_name, to: 21, with: " ")
      <> string.pad_end(p.initial_call, to: 31, with: " ")
      <> string.pad_start(int.to_string(p.message_queue_len), to: 5, with: " ")
      <> "  "
      <> string.pad_start(int.to_string(p.memory), to: 7, with: " ")
      <> "  "
      <> p.status
    })
    |> string.join("\n")
  header <> rows
}

pub fn format_ets(tables: List(EtsTableInfo)) -> String {
  let header = "TABLE                          TYPE       SIZE   MEMORY  OWNER\n"
  let rows =
    tables
    |> list.map(fn(t) {
      string.pad_end(t.name, to: 31, with: " ")
      <> string.pad_end(t.type_, to: 11, with: " ")
      <> string.pad_start(int.to_string(t.size), to: 4, with: " ")
      <> "  "
      <> string.pad_start(int.to_string(t.memory), to: 7, with: " ")
      <> "  "
      <> t.owner
    })
    |> string.join("\n")
  header <> rows
}

pub fn format_modules(modules: List(ModuleInfo)) -> String {
  modules
  |> list.map(fn(m) {
    m.name <> "  (" <> int.to_string(m.exports) <> " exports)"
  })
  |> string.join("\n")
}
