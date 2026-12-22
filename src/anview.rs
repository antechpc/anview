//! ANVIEW branding: everything that makes this fork ANTECH's build is set here,
//! once, before any configuration is loaded.
//!
//! Only public values belong in this file. The key below is the *public* half of
//! the ID server's key pair; the private half never leaves the server.

use hbb_common::config;
use std::{collections::HashMap, sync::RwLock};

pub const APP_NAME: &str = "ANVIEW";
pub const SERVER: &str = "remote.itantech.com";
pub const SERVER_PUBLIC_KEY: &str = "gAfEsf2wThIJ+Wewi9c9eQSej30UykMALf15GPqFdrI=";

// The user cannot change these.
const FIXED: &[(&str, &str)] = &[
    ("custom-rendezvous-server", SERVER),
    ("relay-server", SERVER),
    ("key", SERVER_PUBLIC_KEY),
    // Knowing the ID and password is enough, nobody has to click "Accept".
    ("approve-mode", "password"),
    // The person in front of the machine must always see what is being done to it.
    ("enable-privacy-mode", "N"),
    ("allow-hide-cm", "N"),
];

const DEFAULTS: &[(&str, &str)] = &[
    // Read out over the phone, so digits only. It is replaced after every login
    // and after ten wrong guesses in a row.
    ("allow-numeric-one-time-password", "Y"),
];

const LOCAL_DEFAULTS: &[(&str, &str)] = &[
    ("lang", "vi"),
    ("theme", "light"),
    ("enable-check-update", "N"),
];

const BUILTIN: &[(&str, &str)] = &[
    ("hide-powered-by-me", "Y"),
    ("hide-server-settings", "Y"),
    ("hide-proxy-settings", "Y"),
    ("hide-websocket-settings", "Y"),
    ("hide-remote-printer-settings", "Y"),
    ("hide-tcp-tunneling-menu", "Y"),
    ("hide-toolbar-tcp-tunneling", "Y"),
    ("hide-view-camera-menu", "Y"),
    ("hide-toolbar-view-camera", "Y"),
];

// There is no account system behind ANVIEW.
const HARD: &[(&str, &str)] = &[("disable-ab", "Y"), ("disable-account", "Y")];

fn fill(target: &RwLock<HashMap<String, String>>, values: &[(&str, &str)]) {
    let mut target = target.write().unwrap();
    for (key, value) in values {
        target.insert((*key).to_owned(), (*value).to_owned());
    }
}

pub fn apply() {
    *config::APP_NAME.write().unwrap() = APP_NAME.to_owned();
    fill(&config::OVERWRITE_SETTINGS, FIXED);
    fill(&config::DEFAULT_SETTINGS, DEFAULTS);
    fill(&config::DEFAULT_LOCAL_SETTINGS, LOCAL_DEFAULTS);
    fill(&config::BUILTIN_SETTINGS, BUILTIN);
    fill(&config::HARD_SETTINGS, HARD);
}
