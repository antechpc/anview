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
    ("theme", "dark"),
    ("enable-check-update", "N"),
    // Windows asks the customer for administrator rights once, when ANVIEW opens.
    // Answering "No" is fine, the technician can ask again during the session.
    ("pre-elevate-service", "Y"),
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

/// Closes older ANVIEW processes of this user that no longer answer. Returns how many.
///
/// The caller has already found the running instance unresponsive. This process, its
/// ancestors (the self-extracting ANVIEW.exe has the same name) and anything started
/// after it are left alone, and so is an installed copy, which its service looks after.
#[cfg(windows)]
pub fn close_stuck_instances() -> usize {
    use hbb_common::{log, sysinfo::System};
    if crate::platform::is_installed() {
        return 0;
    }
    let mut sys = System::new();
    sys.refresh_processes();
    let Some(me) = sys.process((std::process::id() as usize).into()) else {
        return 0;
    };
    let mut family = vec![me.pid()];
    while let Some(parent) = family
        .last()
        .and_then(|pid| sys.process(*pid))
        .and_then(|p| p.parent())
    {
        if family.contains(&parent) {
            break;
        }
        family.push(parent);
    }
    let exe = format!("{}.exe", APP_NAME).to_lowercase();
    let mut closed = 0;
    for (pid, process) in sys.processes() {
        if process.name().to_lowercase() != exe
            || family.contains(pid)
            || process.parent() == Some(me.pid())
            || process.user_id() != me.user_id()
            || process.start_time() >= me.start_time()
        {
            continue;
        }
        let done = process.kill();
        log::info!("Close stuck instance {pid}: {done}");
        if done {
            closed += 1;
        }
    }
    closed
}

/// For a plain double click. If ANVIEW is already open, brings its window to the front
/// and returns true: this process then has nothing left to do. Opening it twice in a
/// row is covered too, the second one waits for the window of the first.
#[cfg(windows)]
pub fn show_open_window() -> bool {
    use hbb_common::log;
    use std::time::{Duration, Instant};
    use winapi::um::winuser::{FindWindowW, SetForegroundWindow, ShowWindow, SW_NORMAL};

    let wide = |s: &str| s.encode_utf16().chain(Some(0)).collect::<Vec<u16>>();
    // The same class name as in flutter/windows/runner/win32_window.cpp.
    let class = wide("FLUTTER_RUNNER_WIN32_WINDOW");
    let title = wide(APP_NAME);
    let start = Instant::now();
    while start.elapsed() < Duration::from_secs(10) {
        if claim_single_instance() {
            return false;
        }
        let window = unsafe { FindWindowW(class.as_ptr(), title.as_ptr()) };
        if !window.is_null() {
            if !window_answers(window) {
                break;
            }
            unsafe {
                ShowWindow(window, SW_NORMAL);
                SetForegroundWindow(window);
            }
            return true;
        }
        std::thread::sleep(Duration::from_millis(200));
    }
    let closed = close_stuck_instances();
    log::warn!("ANVIEW was open but frozen, closed {closed} process(es)");
    std::thread::sleep(Duration::from_millis(300));
    claim_single_instance();
    false
}

/// The mutex is held until this process ends.
#[cfg(windows)]
fn claim_single_instance() -> bool {
    use winapi::{
        shared::winerror::ERROR_ALREADY_EXISTS,
        um::{handleapi::CloseHandle, synchapi::CreateMutexW},
    };
    let name: Vec<u16> = "Local\\ANVIEW-main-window\0".encode_utf16().collect();
    unsafe {
        let mutex = CreateMutexW(std::ptr::null_mut(), 0, name.as_ptr());
        let error = std::io::Error::last_os_error().raw_os_error();
        if mutex.is_null() {
            // Held by an ANVIEW that runs as administrator.
            return false;
        }
        if error == Some(ERROR_ALREADY_EXISTS as i32) {
            CloseHandle(mutex);
            return false;
        }
    }
    true
}

#[cfg(windows)]
fn window_answers(window: winapi::shared::windef::HWND) -> bool {
    use winapi::{
        shared::winerror::ERROR_ACCESS_DENIED,
        um::winuser::{SendMessageTimeoutW, SMTO_ABORTIFHUNG, WM_NULL},
    };
    let mut reply = 0;
    let sent =
        unsafe { SendMessageTimeoutW(window, WM_NULL, 0, 0, SMTO_ABORTIFHUNG, 2000, &mut reply) };
    sent != 0 || std::io::Error::last_os_error().raw_os_error() == Some(ERROR_ACCESS_DENIED as i32)
}

/// Ends the process once its windows are closed. A normal exit would unload every
/// audio, video and graphics driver library one by one, and one that hangs there
/// leaves a process behind that keeps the next ANVIEW from starting.
#[cfg(windows)]
#[no_mangle]
pub extern "C" fn anview_exit() {
    // What the exit hooks do: give the customer the wallpaper back and tell the
    // elevated helper to quit. Neither may hold up the exit.
    let cleanup = std::thread::spawn(|| {
        crate::server::connection_shutdown_hook();
        crate::portable_service::client::drop_portable_service_shared_memory();
    });
    for _ in 0..30 {
        if cleanup.is_finished() {
            break;
        }
        std::thread::sleep(std::time::Duration::from_millis(100));
    }
    unsafe {
        use winapi::um::processthreadsapi::{GetCurrentProcess, TerminateProcess};
        TerminateProcess(GetCurrentProcess(), 0);
    }
}

/// For the elevated helper, which runs as SYSTEM: it must never outlive the ANVIEW
/// window that started it, however that window ended. `launch_name` carries the process
/// ID of the window, see `new_shmem_name()` in ipc/portable.rs.
#[cfg(windows)]
pub fn quit_with_window(launch_name: &str) {
    use winapi::um::{
        processthreadsapi::{GetCurrentProcess, OpenProcess, TerminateProcess},
        synchapi::WaitForSingleObject,
        winbase::INFINITE,
        winnt::SYNCHRONIZE,
    };
    let Some(pid) = launch_name
        .rsplitn(4, '_')
        .nth(2)
        .and_then(|pid| pid.parse().ok())
    else {
        return;
    };
    let window = unsafe { OpenProcess(SYNCHRONIZE, 0, pid) } as usize;
    std::thread::spawn(move || {
        if window != 0 {
            unsafe { WaitForSingleObject(window as _, INFINITE) };
        }
        // Time for an orderly end: release pressed keys, stop capturing.
        std::thread::sleep(std::time::Duration::from_secs(3));
        unsafe { TerminateProcess(GetCurrentProcess(), 0) };
    });
}
