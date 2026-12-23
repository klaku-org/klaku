//! `klaku-connect`: Klaku Connect's service on the desktop, and a command
//! line that uses it through its socket, as any app would.

mod client;

use std::path::{Path, PathBuf};
use std::process::ExitCode;
use std::sync::Arc;

use clap::{Parser, Subcommand};
use klaku_connectd::socket::{self, SameUser};
use klaku_connectd::{Relays, Service};
use serde_json::{Value, json};

use crate::client::Client;

#[derive(Parser)]
#[command(name = "klaku-connect", about = "Klaku Connect: this device and the devices paired with it")]
struct Cli {
    /// The service's socket; `$XDG_RUNTIME_DIR/klaku/connect` by default.
    #[arg(long, global = true)]
    socket: Option<PathBuf>,
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Runs the service.
    Serve {
        /// Where the device's key and paired devices are kept;
        /// `$XDG_DATA_HOME/klaku/connect` by default.
        #[arg(long)]
        state: Option<PathBuf>,
        /// Reaches only devices on this network, at addresses they gave,
        /// using no relays or name servers.
        #[arg(long)]
        no_relays: bool,
    },
    /// Says which device this is.
    Whoami,
    /// Names this device, as paired devices will show it.
    Name { name: String },
    /// Makes an invitation for another device to pair with.
    Invite {
        /// How long it can be used for, in seconds.
        #[arg(long, value_name = "SECONDS")]
        r#for: Option<u64>,
    },
    /// Pairs with the device that made an invitation.
    Pair { ticket: String },
    /// Lists the paired devices, and which are online.
    Devices {
        /// Keeps listing them as they change.
        #[arg(long)]
        watch: bool,
    },
    /// Pings a paired device, named by its name or the start of its id.
    Ping { device: String },
    /// Forgets a paired device, named by its name or the start of its id;
    /// it forgets this one too. Pairing again takes a new invitation.
    Forget { device: String },
}

#[tokio::main]
async fn main() -> ExitCode {
    tracing_subscriber::fmt()
        .with_env_filter(tracing_subscriber::EnvFilter::from_default_env())
        .with_writer(std::io::stderr)
        .init();
    let cli = Cli::parse();
    let socket = cli.socket.unwrap_or_else(default_socket);
    let ran = match cli.command {
        Command::Serve { state, no_relays } => {
            let relays = if no_relays { Relays::None } else { Relays::Hosted };
            serve(state.unwrap_or_else(default_state), socket, relays).await
        }
        command => run(&socket, command).await,
    };
    match ran {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("klaku-connect: {error}");
            ExitCode::FAILURE
        }
    }
}

async fn serve(state: PathBuf, socket: PathBuf, relays: Relays) -> Result<(), String> {
    let service = Service::open_with(state.clone(), relays)
        .await
        .map_err(|error| error.to_string())?;
    let listener = socket::bind_file(&socket)
        .await
        .map_err(|error| error.to_string())?;
    eprintln!(
        "klaku-connect: {} ({}), on {}, state in {}",
        service.device_name().unwrap_or_default(),
        service.device_id(),
        socket.display(),
        state.display()
    );
    let service = Arc::new(service);
    let serving = tokio::spawn(socket::serve(Arc::clone(&service), listener, Arc::new(SameUser)));
    let stopped = async {
        let mut terminate = tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate())
            .expect("a handler for SIGTERM");
        tokio::select! {
            _ = tokio::signal::ctrl_c() => {}
            _ = terminate.recv() => {}
        }
    };
    stopped.await;
    serving.abort();
    service.close().await;
    std::fs::remove_file(&socket).ok();
    Ok(())
}

async fn run(socket: &Path, command: Command) -> Result<(), String> {
    let mut client = Client::connect(socket, "connect").await?;
    match command {
        Command::Serve { .. } => unreachable!("served above"),
        Command::Whoami => {
            let device = client.call("device", json!({})).await?;
            println!("{}  {}", device["id"].as_str().unwrap_or(""), device["name"].as_str().unwrap_or(""));
        }
        Command::Name { name } => {
            client.call("set_name", json!({ "name": name })).await?;
        }
        Command::Invite { r#for } => {
            let invitation = client.call("invite", json!({ "seconds": r#for })).await?;
            println!("{}", invitation["ticket"].as_str().unwrap_or(""));
        }
        Command::Pair { ticket } => {
            client.call("pair", json!({ "ticket": ticket })).await?;
            println!("paired");
        }
        Command::Devices { watch } => {
            client.call("watch_devices", json!({})).await?;
            loop {
                let event = client.event().await?;
                if event["event"] != "devices" {
                    continue;
                }
                print_devices(&event["devices"]);
                if !watch {
                    break;
                }
                println!();
            }
        }
        Command::Ping { device } => {
            let id = find(&mut client, &device).await?;
            let ping = client.call("ping", json!({ "device": id })).await?;
            println!(
                "{:.1} ms, {}",
                ping["round_trip_ms"].as_f64().unwrap_or(0.0),
                ping["path"].as_str().unwrap_or("")
            );
        }
        Command::Forget { device } => {
            let id = find(&mut client, &device).await?;
            client.call("forget", json!({ "device": id })).await?;
            println!("forgot {device}");
        }
    }
    Ok(())
}

fn print_devices(devices: &Value) {
    let devices = devices.as_array().cloned().unwrap_or_default();
    if devices.is_empty() {
        println!("no paired devices");
    }
    for device in devices {
        let online = if device["online"] == true { "online " } else { "offline" };
        println!(
            "{online}  {}  {}",
            &device["id"].as_str().unwrap_or("")[..12.min(device["id"].as_str().unwrap_or("").len())],
            device["name"].as_str().unwrap_or("")
        );
    }
}

/// The id of the paired device `named` names: its name, or the start of
/// its id.
async fn find(client: &mut Client, named: &str) -> Result<String, String> {
    client.call("watch_devices", json!({})).await?;
    let devices = loop {
        let event = client.event().await?;
        if event["event"] == "devices" {
            break event["devices"].as_array().cloned().unwrap_or_default();
        }
    };
    let matching: Vec<&Value> = devices
        .iter()
        .filter(|device| {
            device["name"] == named
                || device["id"]
                    .as_str()
                    .is_some_and(|id| id.starts_with(&named.to_ascii_lowercase()))
        })
        .collect();
    match matching.as_slice() {
        [device] => Ok(device["id"].as_str().unwrap_or("").to_owned()),
        [] => Err(format!("no paired device is called {named:?}")),
        _ => Err(format!("more than one paired device matches {named:?}")),
    }
}

fn default_socket() -> PathBuf {
    let runtime = std::env::var_os("XDG_RUNTIME_DIR")
        .map(PathBuf::from)
        .unwrap_or_else(std::env::temp_dir);
    runtime.join("klaku").join("connect")
}

fn default_state() -> PathBuf {
    let data = std::env::var_os("XDG_DATA_HOME")
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|home| PathBuf::from(home).join(".local/share")))
        .unwrap_or_else(|| PathBuf::from("."));
    data.join("klaku").join("connect")
}
