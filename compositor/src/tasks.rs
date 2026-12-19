//! The engine's platform task runner.
//!
//! The embedder API dispatches platform messages, and anything else that needs
//! the platform thread, as *tasks* posted to whichever thread called
//! `FlutterEngineRun`. That's the winit thread, which is parked in the event
//! loop and services nothing on its own. Without a task runner the engine
//! queues platform messages and the embedder never hears from Dart at all,
//! silently: the shell sends, nothing arrives, and nothing reports an error.
//!
//! So tasks are queued here, the loop is woken, and the winit thread runs them
//! at the deadline the engine requested.

use std::sync::Mutex;
use std::thread::ThreadId;

use winit::event_loop::EventLoopProxy;

use crate::embedder as ffi;
use crate::KlakuEvent;

struct Pending {
    task: ffi::FlutterTask,
    target_nanos: u64,
}

// SAFETY: a FlutterTask is an opaque runner pointer plus an id, never
// dereferenced here: the engine makes it and is handed it back, on the
// thread that drains the queue.
unsafe impl Send for Pending {}

pub struct TaskQueue {
    pending: Mutex<Vec<Pending>>,
    main_thread: ThreadId,
    proxy: EventLoopProxy<KlakuEvent>,
}

impl TaskQueue {
    pub fn new(proxy: EventLoopProxy<KlakuEvent>) -> Self {
        TaskQueue {
            pending: Mutex::new(Vec::new()),
            main_thread: std::thread::current().id(),
            proxy,
        }
    }

    pub fn runs_on_current_thread(&self) -> bool {
        std::thread::current().id() == self.main_thread
    }

    fn post(&self, task: ffi::FlutterTask, target_nanos: u64) {
        if let Ok(mut pending) = self.pending.lock() {
            pending.push(Pending { task, target_nanos });
        }
        // Wake the loop; it may be blocked waiting for input that never comes.
        let _ = self.proxy.send_event(KlakuEvent::EngineTask);
    }

    /// Removes every task due at or before `now`, leaving the rest queued.
    /// Returns them alongside the next deadline, if any remains.
    pub fn take_due(&self, now: u64) -> (Vec<ffi::FlutterTask>, Option<u64>) {
        let Ok(mut pending) = self.pending.lock() else {
            return (Vec::new(), None);
        };

        let mut due = Vec::new();
        let mut next: Option<u64> = None;
        pending.retain(|item| {
            if item.target_nanos <= now {
                due.push(item.task);
                false
            } else {
                next = Some(next.map_or(item.target_nanos, |n: u64| n.min(item.target_nanos)));
                true
            }
        });

        (due, next)
    }
}

/// Called by the engine to ask whether it's on the platform thread.
///
/// # Safety
///
/// `user_data` must be the `TaskQueue` that `Engine::run` gave the engine,
/// which keeps it for the life of the process.
pub unsafe extern "C" fn runs_task_on_current_thread(user_data: *mut std::ffi::c_void) -> bool {
    // SAFETY: the caller's contract.
    unsafe { &*(user_data as *const TaskQueue) }.runs_on_current_thread()
}

/// Called by the engine to post a task for the platform thread.
///
/// # Safety
///
/// Same as [`runs_task_on_current_thread`].
pub unsafe extern "C" fn post_task(
    task: ffi::FlutterTask,
    target_time_nanos: u64,
    user_data: *mut std::ffi::c_void,
) {
    // SAFETY: the caller's contract.
    unsafe { &*(user_data as *const TaskQueue) }.post(task, target_time_nanos);
}
