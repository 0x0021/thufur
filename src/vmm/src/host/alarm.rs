use std::{
    sync::{Condvar, Mutex, MutexGuard},
    time::Duration,
};

pub(crate) struct Alarm(Condvar);

impl Alarm {
    pub fn new() -> std::io::Result<Self> {
        Ok(Self(Condvar::new()))
    }

    pub fn notify(&self) {
        self.0.notify_one();
    }

    pub fn wait<'a, T>(
        &self,
        _: &'a Mutex<T>,
        state: MutexGuard<'a, T>,
        timeout: Option<Duration>,
    ) -> MutexGuard<'a, T> {
        match timeout {
            Some(delay) => self.0.wait_timeout(state, delay).unwrap().0,
            None => self.0.wait(state).unwrap(),
        }
    }
}
