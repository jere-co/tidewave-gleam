import gleam/option.{None, Some}
import tidewave_gleam/auth

pub fn loopback_ipv4_test() {
  assert auth.is_loopback("127.0.0.1") == True
  assert auth.is_loopback("127.5.6.7") == True
}

pub fn loopback_ipv6_test() {
  assert auth.is_loopback("::1") == True
  assert auth.is_loopback("::ffff:127.0.0.1") == True
}

pub fn non_loopback_test() {
  assert auth.is_loopback("10.0.0.5") == False
  assert auth.is_loopback("192.168.1.1") == False
  assert auth.is_loopback("8.8.8.8") == False
}

pub fn root_path_is_not_protected_test() {
  assert auth.is_protected("/") == False
  assert auth.is_protected("") == False
}

pub fn protected_paths_test() {
  assert auth.is_protected("/config") == True
  assert auth.is_protected("/config/") == True
  assert auth.is_protected("/mcp") == True
  assert auth.is_protected("/mcp/") == True
  assert auth.is_protected("config") == True
  assert auth.is_protected("mcp") == True
}

pub fn unprotected_paths_test() {
  assert auth.is_protected("/") == False
  assert auth.is_protected("/index") == False
  assert auth.is_protected("/random") == False
}

pub fn allow_loopback_no_origin_test() {
  let d =
    auth.check(
      ip: "127.0.0.1",
      origin: None,
      path: "/mcp",
      allow_remote_access: False,
    )
  assert d == auth.Allow
}

pub fn deny_remote_when_disabled_test() {
  let d =
    auth.check(
      ip: "10.0.0.5",
      origin: None,
      path: "/mcp",
      allow_remote_access: False,
    )
  assert d == auth.DenyRemote
}

pub fn allow_remote_when_enabled_test() {
  let d =
    auth.check(
      ip: "10.0.0.5",
      origin: None,
      path: "/mcp",
      allow_remote_access: True,
    )
  assert d == auth.Allow
}

pub fn deny_origin_on_protected_path_test() {
  let d =
    auth.check(
      ip: "127.0.0.1",
      origin: Some("https://evil.example"),
      path: "/mcp",
      allow_remote_access: False,
    )
  assert d == auth.DenyOrigin
}

pub fn allow_origin_on_root_test() {
  let d =
    auth.check(
      ip: "127.0.0.1",
      origin: Some("https://evil.example"),
      path: "/",
      allow_remote_access: False,
    )
  assert d == auth.Allow
}

pub fn remote_dominates_origin_test() {
  // When both checks fail, the remote-IP rejection comes first — same order
  // as the Phoenix package, where check_remote_ip runs before check_origin.
  let d =
    auth.check(
      ip: "10.0.0.5",
      origin: Some("https://evil.example"),
      path: "/mcp",
      allow_remote_access: False,
    )
  assert d == auth.DenyRemote
}
