use std::process::{Child, Command};
use std::os::unix::process::CommandExt;

fn kill_bridge(child: &mut Child) {
    #[cfg(unix)]
    {
        // negative pid = whole group
        let _ = Command::new("kill")
            .args(["-TERM", &format!("-{}", child.id())])
            .status();
    }
    // fallback
    let _ = child.kill(); 
    let _ = child.wait();
}


//Start the Python bridge (tracking + parallax mapping) that serves the eye
//position on 127.0.0.1:8765. The child is returned so the shell can kill it
pub fn spawn_bridge() -> Option<Child> {
    // mac fix
    let p_version = std::env::var("PRALAX_PYTHON").ok();


    let python: Option<String> = p_version.or_else(|| {
        ["python3", "python"]
            .iter()
            .find(|p| Command::new(p).arg("--version").output().is_ok())
            .map(|p| p.to_string())
    });


    let script = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
        .parent()? // GUI/src-tauri -> GUI
        .parent()? // GUI -> repo root
        .join("FaceTracking")
        .join("bridge.py");

    python.and_then(|p| { 
        let mut cmd = Command::new(&p);
        cmd.arg(&script).arg("--camera");
        #[cfg(unix)]
        {
            cmd.process_group(0); 
        }
        cmd.spawn().ok()
    })
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let mut bridge = spawn_bridge();

    match &bridge {
        Some(child) => eprintln!("pralax: bridge started, pid {}", child.id()),
        None => eprintln!("pralax: could not start the Python bridge; ..."),
    }

    if bridge.is_none() {
        eprintln!(
            "pralax: could not start the Python bridge; \
             start it manually with `python FaceTracking/bridge.py`"
        );
    }

    let app = tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .build(tauri::generate_context!())
        .expect("error while building tauri application");

    let _ = app.run(move |_app, event| match event {
        tauri::RunEvent::WindowEvent { event: tauri::WindowEvent::Destroyed, .. }
        | tauri::RunEvent::ExitRequested { .. }
        | tauri::RunEvent::Exit => {
            if let Some(mut child) = bridge.take() {
                eprintln!("pralax: killing bridge pid {}", child.id());
                kill_bridge(&mut child);
            }
        }
        _ => {}
    });

    //Sidecar lifecycle: stop the bridge when the app exits.
    // this in fact did not work as the process got trapped inside app.run Tauri has Events for
    // Exit, migrated this feature in the app.run to capture when the app exits 
    /* if let Some(mut child) = bridge.take() {
        let _ = child.kill();
        let _ = child.wait();
    }*/
}
