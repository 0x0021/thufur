import SwiftUI

/// What the section does with a stretch of time, so that a machine leaves
/// its own setting unset while it follows the default.
enum IdlePause {
  /// The stretch a machine follows while the default keeps it running: a
  /// minute.
  static let unset = 1

  /// The machine's own setting for a stretch of `minutes`: a stretch the
  /// default already names is the default itself, so the machine keeps
  /// following it instead of naming it again.
  static func setting(_ minutes: Int, defaultMinutes: Int) -> Int? {
    if minutes == defaultMinutes { return nil }
    return minutes
  }

  /// The machine's own setting when the user turns the pause on: a default
  /// that already pauses the machine is followed, and one that keeps it
  /// running needs a stretch of its own.
  static func turningOn(defaultMinutes: Int) -> Int? {
    if defaultMinutes > 0 { return nil }
    return unset
  }

  /// The machine's own setting when the user turns the pause off: the
  /// machine never pauses itself.
  static func turningOff() -> Int? {
    0
  }
}

/// How long a machine may sit untouched before it pauses itself: the
/// machine's own setting, or the default it leaves to the app.
struct IdlePauseSection: View {
  /// The machine's own setting in minutes; `nil` follows `defaultMinutes`.
  @Binding var minutes: Int?
  /// What the machine does when it leaves the setting unset: `0` keeps it
  /// running, any other value pauses it after that many minutes.
  let defaultMinutes: Int
  @State private var custom: Bool

  private static let presets = [1, 5, 10, 15, 30, 60, 120]
  private static let customTag = -1
  private static let limit = 1440

  init(minutes: Binding<Int?>, defaultMinutes: Int) {
    _minutes = minutes
    self.defaultMinutes = defaultMinutes
    let value = minutes.wrappedValue ?? defaultMinutes
    _custom = State(initialValue: value > 0 && !Self.presets.contains(value))
  }

  /// What the machine does now: its own setting, or the default.
  private var effective: Int { minutes ?? defaultMinutes }

  var body: some View {
    Section {
      Toggle(
        L10n.pauseWhenIdle.text,
        isOn: Binding(
          get: { effective > 0 },
          set: { on in
            if on {
              // The default already pauses the machine, so the setting
              // follows it; only a machine whose default keeps it running
              // needs a stretch of its own.
              minutes = IdlePause.turningOn(defaultMinutes: defaultMinutes)
              custom = false
            } else {
              minutes = IdlePause.turningOff()
            }
          })
      )
      .toggleStyle(.switch)
      .accessibilityIdentifier("idle-pause-toggle")
      if effective > 0 {
        Picker(L10n.idleTime.text, selection: choice) {
          ForEach(Self.presets, id: \.self) { preset in
            Text(VMFormat.idleTime(preset)).tag(preset)
          }
          Text(L10n.custom.text).tag(Self.customTag)
        }
        .accessibilityIdentifier("idle-pause-time")
        if custom {
          LabeledContent(L10n.customIdleTime.text) {
            HStack(spacing: 6) {
              TextField(
                L10n.customIdleTime.text, value: clamped, format: .number.grouping(.never)
              )
              .labelsHidden()
              .multilineTextAlignment(.trailing)
              .frame(width: 56)
              .accessibilityIdentifier("idle-pause-minutes")
              Stepper(L10n.customIdleTime.text, value: clamped, in: 1...Self.limit)
                .labelsHidden()
              Text(L10n.minutesUnit.text).foregroundStyle(.secondary)
            }
          }
        }
      }
    } header: {
      Text(L10n.idlePause.text)
    } footer: {
      VStack(alignment: .leading, spacing: 6) {
        Text(L10n.pauseWhenIdleDescription.text)
        Text(L10n.pauseWhenIdleDefault.text)
        if minutes != nil {
          Button(L10n.useDefault.text) {
            minutes = nil
            custom = false
          }
        }
      }
    }
  }

  /// A stretch the default already names is the default itself, so the
  /// machine keeps following it rather than naming it again: a machine that
  /// names its own stretch keeps it when the default changes.
  private func setting(_ value: Int) {
    minutes = IdlePause.setting(value, defaultMinutes: defaultMinutes)
  }

  private var choice: Binding<Int> {
    Binding(
      get: { custom ? Self.customTag : effective },
      set: { value in
        if value == Self.customTag {
          custom = true
          if effective == 0 { minutes = IdlePause.unset }
        } else {
          custom = false
          setting(value)
        }
      })
  }

  private var clamped: Binding<Int> {
    Binding(
      get: { min(max(effective, 1), Self.limit) },
      set: { setting(min(max($0, 1), Self.limit)) })
  }
}
