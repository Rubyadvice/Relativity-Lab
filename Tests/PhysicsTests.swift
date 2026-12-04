import RelativityPhysics
import XCTest

final class PhysicsTests: XCTestCase {
  func testTripAndFrame() {
    let end = Event(8, 10).boosted(0.8)
    XCTAssertEqual(end.x, 0, accuracy: 1e-12)
    XCTAssertEqual(end.t, 6, accuracy: 1e-12)
    XCTAssertEqual(end.t * end.t - end.x * end.x, 100 - 64, accuracy: 1e-12)
    XCTAssertEqual(Event(0, 0).boosted(0.8).t, 0)
  }
  func testTides() {
    let shape = Field.cloud(radius: 7e6, seconds: 20)
    XCTAssertEqual(shape.radial - 1, 2 * (1 - shape.transverse), accuracy: 1e-15)
  }
  func testClocks() {
    let r = 6371000.0
    let gain = Field.excess(inner: r, height: 100, gm: Field.earthGM)
    XCTAssertEqual(gain * 86400 * 1e9, 0.944, accuracy: 0.01)
    XCTAssertEqual(Field.excess(inner: r, height: 0, gm: Field.earthGM), 0)
    let reverse = Field.excess(inner: r + 100, height: -100, gm: Field.earthGM)
    XCTAssertEqual(reverse, -gain / (1 + gain), accuracy: 1e-26)
  }
  func testCompactPresetCoversPlayback() {
    let orbit = Orbit(k: 0.018, turns: 12)
    XCTAssertGreaterThan(orbit.periapses.count, 8)
    XCTAssertGreaterThan(orbit.advance, 0)
    XCTAssertTrue(orbit.points.allSatisfy { $0.radius.isFinite && $0.radius > 0 })
  }
  func testOrbitConvergence() {
    let convert = 180 / Double.pi * 3600 * 36525 / 87.969
    let a = Orbit(k: Orbit.mercury).advance * convert
    XCTAssertEqual(a, 42.98, accuracy: 0.43)
    XCTAssertEqual(Orbit(k: Orbit.mercury, steps: 3200).advance * convert, a, accuracy: 0.215)
    XCTAssertEqual(Orbit(k: 0).advance * convert, 0, accuracy: 0.215)
  }
}
