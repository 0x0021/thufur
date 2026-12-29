import XCTest

@testable import Thufur

/// A stretch the default already names is the default itself: the machine
/// keeps following it instead of naming it again, so a change of the default
/// is not written into the configuration.
final class IdlePauseTests: XCTestCase {
  func testTheDefaultIsNotWrittenAsTheMachinesOwnSetting() {
    XCTAssertNil(IdlePause.setting(1, defaultMinutes: 1))
    XCTAssertEqual(IdlePause.setting(5, defaultMinutes: 1), 5)
    XCTAssertEqual(IdlePause.setting(1, defaultMinutes: 0), 1)
  }

  func testTurningThePauseOnFollowsTheDefault() {
    // A default that pauses the machine needs no stretch of its own.
    XCTAssertNil(IdlePause.turningOn(defaultMinutes: 1))
    // A default that keeps the machine running does.
    XCTAssertEqual(IdlePause.turningOn(defaultMinutes: 0), IdlePause.unset)
  }

  func testTurningThePauseOffStopsIt() {
    XCTAssertEqual(IdlePause.turningOff(), 0)
  }
}
