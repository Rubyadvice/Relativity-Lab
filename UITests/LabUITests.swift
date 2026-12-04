import XCTest

final class LabUITests: XCTestCase {
  func testOriginsChapters() {
    let app = XCUIApplication()
    app.launch()
    for (topic, title) in [
      ("Comparing clocks", "How can two observers compare measurements?"),
      ("Detecting curvature", "What can you measure inside a falling cabin?"),
      ("Finding the metric", "Which geometry describes the Sun’s exterior?"),
    ] {
      app.buttons["Origins and Derivations"].click()
      app.radioButtons[topic].click()
      XCTAssertTrue(app.staticTexts[title].exists)
      app.buttons["Lightning and the train"].click()
      XCTAssertTrue(app.buttons["Step"].exists)
    }
  }
  func testExplanationReader() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["Explanation"].click()
    let part = app.links["Part III: High School Level"].firstMatch
    XCTAssertTrue(part.waitForExistence(timeout: 10))
    part.click()
    XCTAssertTrue(app.webViews.firstMatch.exists)
    app.buttons["Lightning and the train"].click()
    XCTAssertTrue(app.buttons["Step"].exists)
  }
  func testAtlas() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["Explore concepts"].click()
    for title in [
      "Equivalence principle", "Rotating clocks and rods", "Non-Euclidean geometry",
      "Gaussian coordinates", "Tensor calculus primer", "Metric tensor", "Geodesics",
      "Riemann–Christoffel tensor", "Gravitational field equations",
      "Gravity, matter and electromagnetism", "Gravitational redshift", "Light bending",
      "Mercury’s perihelion precession", "Minkowski spacetime", "Special relativity",
      "Energy–momentum tensor",
    ] {
      app.popUpButtons.firstMatch.click()
      app.menuItems[title].click()
      XCTAssertTrue(app.staticTexts[title].exists)
      XCTAssertTrue(app.sliders.firstMatch.exists)
    }
  }
  func testStudio() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["Thought experiments"].click()
    app.radioButtons["Freely falling"].click()
    XCTAssertTrue(app.sliders.firstMatch.exists)
    app.buttons["Mathematical overview"].click()
    app.buttons["Tμν"].click()
    XCTAssertTrue(app.staticTexts["Stress-energy"].exists)
    app.buttons["Derivation from scratch"].click()
    for _ in 0..<5 { app.buttons["Next step"].click() }
    XCTAssertFalse(app.buttons["Next step"].isEnabled)
    app.buttons["Historical evolution"].click()
    app.buttons["25 Nov"].click()
    XCTAssertTrue(app.staticTexts["The trace term"].exists)
  }
  func testExplore() {
    let app = XCUIApplication()
    app.launch()
    for name in [
      "Lightning and the train", "The falling laboratory", "Clocks at different heights",
      "Mercury’s turning orbit",
    ] {
      app.buttons[name].click()
      app.buttons["Step"].click()
      app.buttons["Explain"].click()
      app.radioButtons["Reader"].click()
      app.buttons["Explore this experiment"].click()
      XCTAssertTrue(app.buttons["Replay"].exists)
      app.radioButtons["Guided"].click()
      XCTAssertTrue(app.buttons["Hide explanation"].exists)
    }
  }
}
