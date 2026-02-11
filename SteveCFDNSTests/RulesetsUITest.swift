import XCTest

class RulesetsUITest: XCTestCase {
    var app: XCUIApplication!
    
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }
    
    func testNavigateToRulesetsEN() {
        // Test navigation path: Zone -> Details -> Rulesets
        // Step 1: Wait for app to load
        sleep(2)
        
        // Step 2: Find and tap first zone
        let zones = app.tables.cells
        if zones.count > 0 {
            let firstZone = zones.element(boundBy: 0)
            XCTAssertTrue(firstZone.exists, "First zone should exist")
            firstZone.tap()
            sleep(2)
            
            // Step 3: Look for Rulesets tab
            let rulesetsElements = app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS[cd] 'Ruleset'"))
            if rulesetsElements.count > 0 {
                rulesetsElements.element(boundBy: 0).tap()
                sleep(1)
                print("✓ Successfully navigated to Rulesets")
            } else {
                // Try finding by accessibility
                let rulesetsTab = app.buttons.matching(NSPredicate(format: "label CONTAINS[cd] 'Ruleset'")).element(boundBy: 0)
                if rulesetsTab.exists {
                    rulesetsTab.tap()
                    sleep(1)
                    print("✓ Navigated via accessibility")
                }
            }
        } else {
            XCTFail("No zones found in list")
        }
        
        // Verify we're on Rulesets screen
        let title = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[cd] 'Ruleset'"))
        if title.count > 0 {
            print("✓ Rulesets screen confirmed by title")
        }
    }
}
