//! A control connection to the service's socket.

use std::path::Path;

use serde_json::{Value, json};
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::net::UnixStream;
use tokio::net::unix::{OwnedReadHalf, OwnedWriteHalf};

pub struct Client {
    reading: BufReader<OwnedReadHalf>,
    writing: OwnedWriteHalf,
    next_id: u64,
    /// Events read while waiting for an answer.
    events: Vec<Value>,
}

impl Client {
    /// Connects as `app`.
    pub async fn connect(socket: &Path, app: &str) -> Result<Client, String> {
        let stream = UnixStream::connect(socket).await.map_err(|error| {
            format!(
                "no service at {} ({error}); start one with `klaku-connect serve`",
                socket.display()
            )
        })?;
        let (reading, writing) = stream.into_split();
        let mut client = Client {
            reading: BufReader::new(reading),
            writing,
            next_id: 1,
            events: Vec::new(),
        };
        client.send(&json!({ "control": { "app": app } })).await?;
        Ok(client)
    }

    /// Calls `call` with `arguments` and returns what it answered.
    pub async fn call(&mut self, call: &str, arguments: Value) -> Result<Value, String> {
        let id = self.next_id;
        self.next_id += 1;
        let mut request = arguments;
        request["id"] = json!(id);
        request["call"] = json!(call);
        self.send(&request).await?;
        loop {
            let line = self.line().await?;
            if line["id"] == json!(id) {
                return match line.get("error") {
                    Some(error) => Err(error.as_str().unwrap_or("failed").to_owned()),
                    None => Ok(line["ok"].clone()),
                };
            }
            self.events.push(line);
        }
    }

    /// The next event.
    pub async fn event(&mut self) -> Result<Value, String> {
        if !self.events.is_empty() {
            return Ok(self.events.remove(0));
        }
        self.line().await
    }

    async fn send(&mut self, value: &Value) -> Result<(), String> {
        let mut line = value.to_string();
        line.push('\n');
        self.writing
            .write_all(line.as_bytes())
            .await
            .map_err(|error| error.to_string())
    }

    async fn line(&mut self) -> Result<Value, String> {
        let mut line = String::new();
        let read = self
            .reading
            .read_line(&mut line)
            .await
            .map_err(|error| error.to_string())?;
        if read == 0 {
            return Err("the service closed the connection".to_owned());
        }
        serde_json::from_str(&line).map_err(|error| error.to_string())
    }
}
