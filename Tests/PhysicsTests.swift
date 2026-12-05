import RelativityPhysics
import XCTest

final class PhysicsTests: XCTestCase {
  func testSolarLimb() {
    XCTAssertEqual(Field.solarDeflection(impactRadii: 1), 1.751, accuracy: 0.001)
    XCTAssertEqual(Field.solarDeflection(impactRadii: 2), 0.876, accuracy: 0.001)
  }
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

extension PhysicsTests {
  func testTrainRestAndMovingClocks() {
    let resting = TrainLightning(speed: 0)
    let moving = TrainLightning(speed: 0.6)
    for frame in [false, true] {
      XCTAssertEqual(resting.strikeDifference(trainFrame: frame), 0)
      XCTAssertEqual(resting.reception(.front, trainFrame: frame).t, 1)
      XCTAssertEqual(resting.reception(.rear, trainFrame: frame).t, 1)
    }
    XCTAssertEqual(moving.strikeDifference(trainFrame: false), 0)
    XCTAssertEqual(moving.strikeDifference(trainFrame: true), -1.5, accuracy: 1e-12)
    XCTAssertEqual(moving.reception(.front, trainFrame: false).t, 0.625, accuracy: 1e-12)
    XCTAssertEqual(moving.reception(.rear, trainFrame: false).t, 2.5, accuracy: 1e-12)
    XCTAssertEqual(moving.reception(.front, trainFrame: true).t, 0.5, accuracy: 1e-12)
    XCTAssertEqual(moving.reception(.rear, trainFrame: true).t, 2, accuracy: 1e-12)
  }

  func testTrainLightRaysAreNullAndMeetPassenger() {
    for speed in [0.0, 0.6, 0.8] {
      let model = TrainLightning(speed: speed)
      for bolt in TrainLightning.Bolt.allCases {
        let boosted = model.reception(bolt, trainFrame: false).boosted(speed)
        XCTAssertEqual(boosted.t, model.reception(bolt, trainFrame: true).t, accuracy: 1e-12)
        for frame in [false, true] {
          let strike = model.strike(bolt, trainFrame: frame)
          let arrival = model.reception(bolt, trainFrame: frame)
          XCTAssertEqual(abs(arrival.x - strike.x), arrival.t - strike.t, accuracy: 1e-12)
          XCTAssertEqual(
            model.lightPosition(bolt, at: arrival.t, trainFrame: frame)!, arrival.x,
            accuracy: 1e-12)
          XCTAssertNil(model.lightPosition(bolt, at: strike.t - 0.01, trainFrame: frame))
          XCTAssertNil(model.lightPosition(bolt, at: arrival.t + 0.01, trainFrame: frame))
        }
      }
    }
  }
}

extension PhysicsTests {
  func testCabinAccelerometerAndTides() {
    let falling = FallingCabin(freeFall: true)
    let supported = FallingCabin(freeFall: false)
    XCTAssertEqual(falling.accelerometer, 0)
    XCTAssertEqual(supported.accelerometer, 8.1347, accuracy: 0.0001)
    let release = falling.sample(at: 0)
    XCTAssertEqual(release.radial, 1)
    XCTAssertEqual(release.transverse, 1)
    let tides = falling.sample(at: FallingCabin.exampleTime)
    XCTAssertEqual(tides.radial, 1.001859, accuracy: 0.000001)
    XCTAssertEqual(tides.transverse, 0.999070, accuracy: 0.000001)
    XCTAssertEqual(tides.commonDrop, 0)
    let drop = supported.sample(at: 0.3)
    XCTAssertEqual(drop.commonDrop, 0.36606, accuracy: 0.00001)
    XCTAssertEqual(drop.radial, 1)
    XCTAssertEqual(drop.transverse, 1)
  }
}

extension PhysicsTests {
  func testPulseRedshiftAndClockGain() {
    let earth = GravitationalClocks(body: .earth, height: 100)
    XCTAssertEqual(earth.upperGain(lowerSeconds: 86_400) * 1e9, 0.944, accuracy: 0.002)
    XCTAssertLessThan(earth.receivedFrequencyShift(fromUpper: false), 0)
    XCTAssertGreaterThan(earth.receivedIntervalChange(fromUpper: false), 0)
    let strong = GravitationalClocks(body: .compactStar, height: 10_000)
    let up = strong.receivedFrequencyShift(fromUpper: false)
    let down = strong.receivedFrequencyShift(fromUpper: true)
    XCTAssertEqual((1 + up) * (1 + down), 1, accuracy: 1e-12)
    XCTAssertEqual(down, strong.receivedIntervalChange(fromUpper: false), accuracy: 1e-12)
    XCTAssertEqual(up, strong.receivedIntervalChange(fromUpper: true), accuracy: 1e-12)
    for body in GravitationalClocks.Body.allCases {
      let level = GravitationalClocks(body: body, height: 0)
      XCTAssertEqual(level.receivedFrequencyShift(fromUpper: false), 0)
      XCTAssertEqual(level.receivedFrequencyShift(fromUpper: true), 0)
      XCTAssertEqual(level.upperGain(lowerSeconds: 86_400), 0)
    }
  }
}

extension PhysicsTests {
  func testPerihelionPlaybackAndReference() {
    let mercury = OrbitPreset.mercury.orbit
    let reference = OrbitPreset.reference
    XCTAssertEqual(mercury.angle(atCycle: 0), 0)
    XCTAssertEqual(mercury.angle(atCycle: 1), mercury.periapses[1], accuracy: 1e-12)
    XCTAssertEqual(
      mercury.angle(atCycle: 1.5),
      (mercury.periapses[1] + mercury.periapses[2]) / 2, accuracy: 1e-12)
    XCTAssertEqual(mercury.radius(atAngle: 0), mercury.points[0].radius, accuracy: 1e-12)
    XCTAssertEqual(
      mercury.radius(atAngle: mercury.angle(atCycle: 8)),
      mercury.points[0].radius, accuracy: 1e-8)
    XCTAssertEqual(mercury.accumulatedAdvance(after: 0), 0)
    XCTAssertEqual(
      mercury.accumulatedAdvance(after: 8),
      8 * mercury.advance, accuracy: 1e-9)
    XCTAssertEqual(reference.accumulatedAdvance(after: 8), 0, accuracy: 1e-8)
    XCTAssertGreaterThan(
      OrbitPreset.compact.orbit.accumulatedAdvance(after: 1),
      mercury.accumulatedAdvance(after: 1))
  }
}
