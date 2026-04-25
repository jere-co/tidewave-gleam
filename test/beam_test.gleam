import gleam/list
import gleam/string
import tidewave_gleam/beam

pub fn list_processes_returns_non_empty_test() {
  let processes = beam.list_processes()
  assert processes != []
}

pub fn list_processes_records_have_pid_test() {
  let processes = beam.list_processes()
  let assert [first, ..] = processes
  // PID strings always start with "<".
  assert string.starts_with(first.pid, "<") == True
}

pub fn list_ets_tables_returns_some_table_test() {
  let tables = beam.list_ets_tables()
  // The Erlang runtime always has at least one ETS table (e.g. `code`).
  assert tables != []
}

pub fn list_modules_includes_erlang_test() {
  let modules = beam.list_modules()
  let names = list.map(modules, fn(m) { m.name })
  assert list.contains(names, "erlang") == True
}

pub fn format_processes_includes_header_test() {
  let processes = beam.list_processes()
  let s = beam.format_processes(processes)
  assert string.contains(s, "PID")
  assert string.contains(s, "MEMORY")
}

pub fn format_processes_handles_empty_test() {
  let s = beam.format_processes([])
  // Empty data still emits the header + empty row separator, never crashes.
  assert string.contains(s, "PID")
}

pub fn format_ets_handles_empty_test() {
  let s = beam.format_ets([])
  assert string.contains(s, "TABLE")
}

pub fn format_modules_renders_count_test() {
  let modules = beam.list_modules()
  let s = beam.format_modules(modules)
  assert string.contains(s, "exports")
}
