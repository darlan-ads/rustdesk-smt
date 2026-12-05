//! SMT Acesso Remoto: identity and fixed server of this fork.
//!
//! Every fork-specific default lives here so upstream merges touch only the
//! one-line hooks that call into this module. See `smt/docs/cliente.md`.

use base::config::keys;
use hbb_common::config;

/// Technical name: config folder, Windows service, install folder, installed
/// exe, URI scheme. Installers interpolate it into privileged scripts, so only
/// ASCII letters, digits, `-` and `_` are accepted (no spaces).
pub const APP_NAME: &str = "SMTAcessoRemoto";

/// Name shown to the user (window titles, translations, tray).
pub const DISPLAY_NAME: &str = "SMT Acesso Remoto";

/// ID/relay server. Build-time override: `SMT_RENDEZVOUS_SERVER`.
pub const RENDEZVOUS_SERVER: &str = env_or(
    option_env!("SMT_RENDEZVOUS_SERVER"),
    "acesso.smtsystems.com.br",
);

/// Public key of the server (content of `id_ed25519.pub` on the VPS).
/// Build-time override: `SMT_RS_PUB_KEY`.
// Server: VPS smt-acesso-remoto (Locaweb ZP01), generated 2026-12-05.
pub const RS_PUB_KEY: &str = env_or(
    option_env!("SMT_RS_PUB_KEY"),
    "q4SGNfOHAl3JWNOcZ+rpdyD7crUpT4srQZE0yRzqbQU=",
);

/// Upstream updates come from api.rustdesk.com / github.com/rustdesk and would
/// replace this build with stock RustDesk, so the check never runs.
pub const UPDATE_CHECK_ENABLED: bool = false;

const fn env_or(value: Option<&'static str>, default: &'static str) -> &'static str {
    match value {
        Some(v) if !v.is_empty() => v,
        _ => default,
    }
}

/// Applies the built-in configuration, the same globals a signed `custom.txt`
/// fills for upstream custom clients. Must run before `Config` is first read.
pub fn init() {
    *config::APP_NAME.write().unwrap() = APP_NAME.to_owned();
    // Overwritten options are returned by `Config::get_option` and refused by
    // `Config::set_option`, so the user cannot point the client elsewhere.
    {
        let mut settings = config::OVERWRITE_SETTINGS.write().unwrap();
        for (k, v) in [
            (keys::OPTION_CUSTOM_RENDEZVOUS_SERVER, RENDEZVOUS_SERVER),
            (keys::OPTION_RELAY_SERVER, RENDEZVOUS_SERVER),
            (keys::OPTION_KEY, RS_PUB_KEY),
            (keys::OPTION_ALLOW_AUTO_UPDATE, "N"),
        ] {
            settings.insert(k.to_owned(), v.to_owned());
        }
    }
    {
        let mut builtin = config::BUILTIN_SETTINGS.write().unwrap();
        builtin.insert(keys::OPTION_HIDE_SERVER_SETTINGS.to_owned(), "Y".to_owned());
        // No API server (no RustDesk Server Pro): `get_api_server` returns "".
        builtin.insert(keys::OPTION_REGISTER_DEVICE.to_owned(), "N".to_owned());
    }
    {
        let mut hard = config::HARD_SETTINGS.write().unwrap();
        hard.insert("disable-account".to_owned(), "Y".to_owned());
        hard.insert("disable-ab".to_owned(), "Y".to_owned());
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn app_name_is_accepted_by_installers() {
        assert!(APP_NAME
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_'));
        assert_ne!(APP_NAME, "RustDesk");
    }

    #[test]
    fn build_time_override_falls_back_on_empty() {
        assert_eq!(env_or(None, "default"), "default");
        assert_eq!(env_or(Some(""), "default"), "default");
        assert_eq!(env_or(Some("abc"), "default"), "abc");
    }
}
