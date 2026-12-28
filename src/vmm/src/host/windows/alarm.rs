use std::{
    io,
    os::windows::io::{AsRawHandle, FromRawHandle, OwnedHandle},
    ptr::null,
    sync::{Mutex, MutexGuard},
    time::Duration,
};
use thufur_platform::{check, event};
use windows_sys::Win32::{Foundation::WAIT_FAILED, System::Threading::*};

// A condition variable can sleep through several 1 ms guest ticks.
pub(crate) struct Alarm {
    changed: OwnedHandle,
    timer: OwnedHandle,
}

impl Alarm {
    pub fn new() -> io::Result<Self> {
        let flags = CREATE_WAITABLE_TIMER_HIGH_RESOLUTION;
        // SAFETY: The unnamed timer belongs to the caller.
        let timer = unsafe {
            let handle = CreateWaitableTimerExW(null(), null(), flags, TIMER_ALL_ACCESS);
            if handle.is_null() {
                return Err(io::Error::last_os_error());
            }
            OwnedHandle::from_raw_handle(handle)
        };
        Ok(Self {
            changed: event(false)?,
            timer,
        })
    }

    pub fn notify(&self) {
        // SAFETY: The event stays open throughout the call.
        unsafe { check(SetEvent(self.changed.as_raw_handle())).unwrap() }
    }

    pub fn wait<'a, T>(
        &self,
        lock: &'a Mutex<T>,
        state: MutexGuard<'a, T>,
        timeout: Option<Duration>,
    ) -> MutexGuard<'a, T> {
        let handles = [self.changed.as_raw_handle(), self.timer.as_raw_handle()];
        // SAFETY: Both handles and the relative deadline are live for each call.
        unsafe {
            // Clear changes already seen under the lock, including a callback rearming itself.
            check(ResetEvent(handles[0])).unwrap();
            let count = if let Some(timeout) = timeout {
                let due = -i64::try_from(timeout.as_nanos().div_ceil(100)).unwrap_or(i64::MAX);
                check(SetWaitableTimer(handles[1], &due, 0, None, null(), 0)).unwrap();
                2
            } else {
                1
            };
            drop(state);
            let result = WaitForMultipleObjects(count, handles.as_ptr(), 0, INFINITE);
            assert_ne!(result, WAIT_FAILED);
        }
        lock.lock().unwrap()
    }
}
