import gleam/list
import gleam/option.{type Option, Some}
import gleam/string

pub type Decision {
  Allow
  DenyRemote
  DenyOrigin
}

/// Decide whether a request is permitted. The Phoenix package only allows
/// loopback IPs unless `allow_remote_access` is enabled, and rejects any
/// `Origin` header on the protected endpoints (`/config`, `/mcp`) to defeat
/// browser-based CSRF attempts.
pub fn check(
  ip ip: String,
  origin origin: Option(String),
  path path: String,
  allow_remote_access allow_remote_access: Bool,
) -> Decision {
  let remote_ok = allow_remote_access || is_loopback(ip)
  let origin_ok = case is_protected(path), origin {
    True, Some(_) -> False
    _, _ -> True
  }
  case remote_ok, origin_ok {
    False, _ -> DenyRemote
    True, False -> DenyOrigin
    True, True -> Allow
  }
}

/// `True` if the IP is a loopback address. Accepts the IPv4 `127.0.0.0/8`
/// range, the IPv6 `::1` literal, and IPv4-mapped IPv6 (`::ffff:127.x.x.x`).
pub fn is_loopback(ip: String) -> Bool {
  case ip {
    "::1" -> True
    "::ffff:127." <> _ -> True
    _ -> {
      case string.split(ip, ".") {
        ["127", _, _, _] -> True
        _ -> False
      }
    }
  }
}

/// `/config` and `/mcp` (with or without a trailing slash) are CSRF-sensitive
/// — they accept JSON-RPC and may reveal team data.
pub fn is_protected(path: String) -> Bool {
  let normalized = case path {
    "/" <> rest -> rest
    other -> other
  }
  let trimmed = trim_trailing_slash(normalized)
  list.contains(["config", "mcp"], trimmed)
}

fn trim_trailing_slash(s: String) -> String {
  case string.ends_with(s, "/") {
    True -> string.drop_end(s, 1)
    False -> s
  }
}
