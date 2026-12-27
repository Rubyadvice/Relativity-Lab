import XCTest

final class LabUITests: XCTestCase {
  func testEclipseMeasurementRoundTrip() {
    let app = XCUIApplication()
    app.launchArguments = [
      "-recentExperiment", "Light bending",
    ]
    app.launch()
    app.buttons["Light bending"].firstMatch.click()
    app.buttons["2 solar radii"].click()
    XCTAssertTrue(app.staticTexts["2 solar radii"].exists)
    let measurement = app.staticTexts["0.88″"]
    XCTAssertTrue(measurement.waitForExistence(timeout: 5))
    let geometry = app.option("Geometry")
    let otherView = geometry.isSelected ? app.option("Observe") : geometry
    otherView.click()
    XCTAssertTrue(measurement.waitForExistence(timeout: 5))
    app.buttons["All experiments"].click()
    app.buttons["Explanation"].firstMatch.click()
    let jump = app.buttons["Light-bending figure"]
    XCTAssertTrue(jump.waitForExistence(timeout: 10))
    jump.click()
    let figure = app.links["Expand solar deflection"]
    guard figure.waitForExistence(timeout: 5) else {
      return XCTFail("Missing solar deflection figure")
    }
    figure.click()
    app.buttons["2 solar radii"].click()
    app.typeKey(.escape, modifierFlags: [])
    XCTAssertTrue(jump.waitForExistence(timeout: 5), "Esc must return to the reader")
    XCTAssertTrue(
      app.staticTexts.matching(
        NSPredicate(
          format: "label CONTAINS %@ OR value CONTAINS %@", "Your measurement · 2.00",
          "Your measurement · 2.00")
      ).firstMatch.waitForExistence(timeout: 5))
  }
  func testOriginsChapters() {
    let app = XCUIApplication()
    app.launchArguments = ["-recentExperiment", "Lightning and the train"]
    app.launch()
    for (topic, title) in [
      ("Comparing clocks", "How can two observers compare measurements?"),
      ("Detecting curvature", "What can you measure inside a falling cabin?"),
      ("Finding the metric", "Which geometry describes the Sun’s exterior?"),
    ] {
      app.buttons["Origins and Derivations"].firstMatch.click()
      app.option(topic).click()
      XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 3))
      app.buttons["Immersive train"].click()
      XCTAssertTrue(app.buttons["Step"].exists)
    }
  }
  func testExplanationReader() {
    let app = XCUIApplication()
    app.launchArguments = ["-recentExperiment", "Lightning and the train"]
    app.launch()
    app.buttons["Explanation"].firstMatch.click()
    let part = app.links["Part III: High School Level"].firstMatch
    XCTAssertTrue(part.waitForExistence(timeout: 10))
    part.click()
    XCTAssertTrue(app.webViews.firstMatch.exists)
    app.buttons["Immersive train"].click()
    XCTAssertTrue(app.buttons["Step"].exists)
  }
  func testAtlas() {
    let app = XCUIApplication()
    app.launchArguments = ["-recentExperiment", "Lightning and the train"]
    app.launch()
    app.buttons["Explore concepts"].firstMatch.click()
    for title in [
      "Equivalence principle", "Rotating clocks and rods", "Non-Euclidean geometry",
      "Gaussian coordinates", "Tensor calculus primer", "Metric tensor", "Geodesics",
      "Riemann–Christoffel tensor", "Gravitational field equations",
      "Gravity, matter and electromagnetism", "Gravitational redshift", "Light bending",
      "Mercury’s perihelion precession", "Minkowski spacetime", "Special relativity",
      "Energy–momentum tensor", "Chasing light", "Three kinds of interval", "Rapidity",
      "Inverse-square law",
    ] {
      let concept = app.scrollViews.buttons[title].firstMatch
      XCTAssertTrue(concept.waitForExistence(timeout: 3))
      concept.click()
      XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 3))
      XCTAssertTrue(app.sliders.firstMatch.exists)
    }
  }
  func testStudio() {
    let app = XCUIApplication()
    app.launchArguments = ["-recentExperiment", "Lightning and the train"]
    app.launch()
    app.buttons["Field Equation Studio"].firstMatch.click()
    app.option("Freely falling").click()
    XCTAssertTrue(app.sliders.firstMatch.exists)
    app.option("Mathematical overview").click()
    app.buttons["Tμν"].click()
    XCTAssertTrue(app.staticTexts["Stress-energy"].exists)
    app.option("Derivation from scratch").click()
    for _ in 0..<5 { app.buttons["Next step"].click() }
    XCTAssertFalse(app.buttons["Next step"].isEnabled)
    app.option("Historical evolution").click()
    app.option("25 Nov").click()
    XCTAssertTrue(app.staticTexts["The trace term"].exists)
  }
  func testHomeOpensMercuryAndCombinedDisplaysBothViews() {
    let app = XCUIApplication()
    app.launch()
    XCTAssertTrue(app.staticTexts["Immersive Experiments"].waitForExistence(timeout: 5))
    app.buttons["Immersive Mercury"].click()
    let combined = app.option("Combined")
    XCTAssertTrue(combined.waitForExistence(timeout: 5))
    combined.click()
    XCTAssertTrue(app.staticTexts["Orbit"].exists)
    XCTAssertTrue(app.staticTexts["Perihelion"].exists)
    app.buttons["Reset"].click()
    app.buttons["Next perihelion"].click()
    XCTAssertTrue(app.staticTexts["1.00 cycles"].exists)
  }

  func testMotionExperiments() {
    let app = XCUIApplication()
    app.launch()
    for (title, diagram, label) in [
      ("The couch and the doorway", "Geometry", "Room needed"),
      ("The wire and the charge", "Charge count", "Net charge"),
      ("The lamp that loses mass", "Momentum", "Lamp mass"),
      ("The sky at high speed", "Sky map", "Stars in front half"),
    ] {
      app.buttons[title].firstMatch.click()
      let mode = app.option(diagram)
      XCTAssertTrue(mode.waitForExistence(timeout: 5), title)
      mode.click()
      app.buttons["Step"].firstMatch.click()
      let reading = app.descendants(matching: .any).matching(
        NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", label, label))
      XCTAssertTrue(reading.firstMatch.waitForExistence(timeout: 5), label)
    }
    app.buttons["All experiments"].click()
    app.buttons["Home"].firstMatch.click()
    XCTAssertTrue(
      app.staticTexts["Chapter 1: Space and Time Trade Places"].waitForExistence(timeout: 5))
  }

  func testBeyondEinsteinMarksUnconfirmedIdeas() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["Field Equation Studio"].firstMatch.click()
    app.option("Beyond Einstein").click()
    XCTAssertTrue(app.staticTexts["Established physics"].waitForExistence(timeout: 5))
    app.option("A hidden dimension").click()
    XCTAssertTrue(app.staticTexts["Unconfirmed idea"].waitForExistence(timeout: 5))
  }
}

extension XCUIApplication {
  /// One choice in a `GlassSelection` picker, which exposes each choice as a button.
  fileprivate func option(_ title: String) -> XCUIElement { buttons[title].firstMatch }
}
