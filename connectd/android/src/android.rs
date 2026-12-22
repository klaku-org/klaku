use std::ffi::c_void;
use std::sync::{Arc, Mutex, OnceLock};

use jni::objects::{Global, JClass, JObject, JString, JValue};
use jni::{EnvUnowned, JavaVM, jni_sig, jni_str};
use klaku_connectd::Service;
use klaku_connectd::socket::{self, Callers};
use tokio::runtime::Runtime;
use tokio::task::JoinHandle;

/// The abstract socket every Klaku app on the phone reaches the service at.
const SOCKET: &str = "klaku-connect";

/// The service while it runs.
struct Running {
    runtime: Runtime,
    service: Arc<Service>,
    serving: JoinHandle<()>,
}

static RUNNING: Mutex<Option<Running>> = Mutex::new(None);

/// The Java VM and `Native`, kept to ask Kotlin about a caller from the
/// service's own threads.
static KOTLIN: OnceLock<(JavaVM, Global<JClass<'static>>)> = OnceLock::new();

/// The application context, kept for as long as the process runs, since
/// Iroh reads the phone's DNS servers through it.
static CONTEXT: OnceLock<Global<JObject<'static>>> = OnceLock::new();

/// Allows the app itself, and apps Kotlin says are signed with its key.
struct KlakuApps;

impl Callers for KlakuApps {
    fn allows(&self, uid: u32) -> bool {
        // SAFETY: getuid takes nothing, cannot fail and touches no memory.
        if uid == unsafe { libc::getuid() } {
            return true;
        }
        let Some((vm, native)) = KOTLIN.get() else {
            return false;
        };
        let Ok(uid) = i32::try_from(uid) else {
            return false;
        };
        vm.attach_current_thread(|env| -> jni::errors::Result<bool> {
            env.call_static_method(
                native,
                jni_str!("isKlakuApp"),
                jni_sig!("(I)Z"),
                &[JValue::Int(uid)],
            )?
            .z()
        })
        .unwrap_or(false)
    }
}

/// Starts the service with its state in `state`, naming the device `name`
/// unless a name was chosen before. Answers null once it is listening, or
/// why it could not start. Starting it while it runs does nothing.
#[unsafe(no_mangle)]
pub extern "system" fn Java_org_klaku_connect_Native_start<'caller>(
    mut unowned: EnvUnowned<'caller>,
    native: JClass<'caller>,
    context: JObject<'caller>,
    state: JString<'caller>,
    name: JString<'caller>,
) -> JString<'caller> {
    let outcome = unowned.with_env(|env| -> jni::errors::Result<JString<'caller>> {
        let state = state.try_to_string(env)?;
        let name = name.try_to_string(env)?;
        if KOTLIN.get().is_none() {
            // The service's own news, and others' warnings: Iroh enters a span
            // for each packet, which arrives here as a record, and the netlink
            // crate warns of every interface type Android has that it lacks.
            android_logger::init_once(
                android_logger::Config::default()
                    .with_tag("klaku-connect")
                    .with_max_level(log::LevelFilter::Info)
                    .with_filter(
                        android_logger::FilterBuilder::new()
                            .parse("warn,klaku_connectd=info,klaku_connectd_android=info,netlink_packet_route=error")
                            .build(),
                    ),
            );
            let vm = env.get_java_vm()?;
            let native = env.new_global_ref(native)?;
            let context = CONTEXT.get_or_init(|| {
                env.new_global_ref(context)
                    .expect("a global reference to the context")
            });
            // SAFETY: the VM lives as long as the process, and the context is
            // a global reference held in a static, so never released: both
            // stay valid until the process exits, as Iroh requires.
            unsafe {
                iroh::dns::install_android_jni_context(
                    vm.get_raw().cast::<c_void>(),
                    context.as_raw().cast::<c_void>(),
                );
            }
            let _ = KOTLIN.set((vm, native));
        }
        let answer = match start(state, name) {
            Ok(()) => return Ok(JString::null()),
            Err(error) => error,
        };
        log::error!("{answer}");
        JString::from_str(env, answer)
    });
    outcome.resolve::<jni::errors::ThrowRuntimeExAndDefault>()
}

/// Stops the service, if it runs.
#[unsafe(no_mangle)]
pub extern "system" fn Java_org_klaku_connect_Native_stop<'caller>(
    _unowned: EnvUnowned<'caller>,
    _native: JClass<'caller>,
) {
    let running = RUNNING.lock().expect("the service is not poisoned").take();
    if let Some(running) = running {
        running.serving.abort();
        running.runtime.block_on(running.service.close());
    }
}

fn start(state: String, name: String) -> Result<(), String> {
    let mut running = RUNNING.lock().expect("the service is not poisoned");
    if running.is_some() {
        return Ok(());
    }
    let runtime = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .thread_name("klaku-connect")
        .build()
        .map_err(|error| error.to_string())?;
    let (service, serving) = runtime.block_on(async {
        let service = Service::open(state.into())
            .await
            .map_err(|error| error.to_string())?;
        if !service.has_chosen_name().map_err(|error| error.to_string())? {
            service
                .set_device_name(&name)
                .map_err(|error| error.to_string())?;
        }
        let listener = socket::bind_abstract(SOCKET).map_err(|error| error.to_string())?;
        let service = Arc::new(service);
        let serving = tokio::spawn(socket::serve(
            Arc::clone(&service),
            listener,
            Arc::new(KlakuApps),
        ));
        log::info!(
            "listening as {} on @{SOCKET}",
            service.device_id()
        );
        Ok::<_, String>((service, serving))
    })?;
    *running = Some(Running {
        runtime,
        service,
        serving,
    });
    Ok(())
}
