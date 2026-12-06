import XCTest

final class SubGuardUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testFullUserJourneyLightMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "-lightMode"]
        app.launch()

        try runAudit(in: app, prefix: "Light", testCreationFromCatalog: true)
    }

    func testFullUserJourneyDarkMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "-darkMode"]
        app.launch()

        try runAudit(in: app, prefix: "Dark", testCreationFromCatalog: false)
    }

    private func runAudit(in app: XCUIApplication, prefix: String, testCreationFromCatalog: Bool) throws {
        // 1. Dashboard
        let monthlyTotal = app.staticTexts["heroMonthlyTotal"]
        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 8), "Hero monthly total should appear")

        let addButton = app.buttons["addSubscriptionButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5) && addButton.isHittable, "Add button must be hittable")

        let trialCard = app.buttons["subscriptionCard_ChatGPT Plus"]
        XCTAssertTrue(trialCard.waitForExistence(timeout: 5) && trialCard.isHittable, "ChatGPT Plus card must be hittable")

        captureScreenshot(app: app, name: "\(prefix)_01_Dashboard")

        // Filter check
        let streamingChip = app.buttons["categoryChip_streaming"]
        if streamingChip.waitForExistence(timeout: 3) && streamingChip.isHittable {
            streamingChip.tap()
            XCTAssertTrue(app.buttons["subscriptionCard_Netflix"].waitForExistence(timeout: 4))
            app.buttons["categoryChip_all"].tap()
        }

        // 2. Detail View
        trialCard.tap()
        let closeDetail = app.buttons["closeDetailButton"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5) && closeDetail.isHittable, "Close detail button must be hittable")
        XCTAssertTrue(app.buttons["detailEditButton"].isHittable, "Edit button must be hittable")
        XCTAssertTrue(app.buttons["detailAddToCalendarButton"].exists, "Calendar button must exist")
        captureScreenshot(app: app, name: "\(prefix)_02_SubscriptionDetail")
        closeDetail.tap()

        // 3. Service Catalog
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        let customServiceBtn = app.buttons["customServiceButton"]
        XCTAssertTrue(customServiceBtn.waitForExistence(timeout: 5) && customServiceBtn.isHittable, "Custom service button must be hittable")
        captureScreenshot(app: app, name: "\(prefix)_03_ServiceCatalog")

        // 4. Create Subscription Form
        if testCreationFromCatalog {
            let disneyRow = app.buttons["catalogService_disney_plus"]
            scrollToElement(disneyRow, in: app)
            XCTAssertTrue(disneyRow.waitForExistence(timeout: 5) && disneyRow.isHittable)
            disneyRow.tap()
        } else {
            customServiceBtn.tap()
            let nameField = app.textFields["subscriptionNameField"]
            XCTAssertTrue(nameField.waitForExistence(timeout: 5))
            nameField.tap()
            nameField.typeText("Mi Gimnasio Pro")

            let priceField = app.textFields["subscriptionPriceField"]
            priceField.tap()
            priceField.typeText("29.99")
        }

        let saveButton = app.buttons["saveSubscriptionButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5) && saveButton.isHittable, "Save button must be hittable")

        let leadTimeSameDay = app.buttons["leadTimeChip_0"]
        scrollToElement(leadTimeSameDay, in: app)
        if leadTimeSameDay.exists && leadTimeSameDay.isHittable {
            leadTimeSameDay.tap()
        }

        let customMsgField = app.textViews["customReminderMessageField"].exists
            ? app.textViews["customReminderMessageField"]
            : app.textFields["customReminderMessageField"]
        scrollToElement(customMsgField, in: app)
        if customMsgField.exists && customMsgField.isHittable {
            customMsgField.tap()
            customMsgField.typeText("Revisar antes del cobro")
        }

        captureScreenshot(app: app, name: "\(prefix)_04_SubscriptionForm")
        saveButton.tap()

        let expectedCardName = testCreationFromCatalog ? "subscriptionCard_Disney+" : "subscriptionCard_Mi Gimnasio Pro"
        let newCard = app.buttons[expectedCardName]
        XCTAssertTrue(app.staticTexts["heroMonthlyTotal"].waitForExistence(timeout: 6), "Should return to Dashboard after saving")
        scrollToElement(newCard, in: app, maxSwipes: 6)
        XCTAssertTrue(newCard.exists && newCard.isHittable, "Newly added card \(expectedCardName) must appear and be hittable")

        // 5. Analytics Tab
        let analyticsTab = app.tabBars.buttons["Analíticas"]
        XCTAssertTrue(analyticsTab.waitForExistence(timeout: 5) && analyticsTab.isHittable)
        analyticsTab.tap()
        XCTAssertTrue(app.otherElements["analyticsDonutChart"].waitForExistence(timeout: 6) || app.staticTexts["Gasto por Categoría"].waitForExistence(timeout: 6))
        captureScreenshot(app: app, name: "\(prefix)_05_Analytics")

        // 6. Settings Tab
        let settingsTab = app.tabBars.buttons["Ajustes"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 5) && settingsTab.isHittable)
        settingsTab.tap()
        XCTAssertTrue(app.switches["settingsFaceIDToggle"].waitForExistence(timeout: 5))
        captureScreenshot(app: app, name: "\(prefix)_06_Settings")
    }

    private func scrollToElement(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 5) {
        var attempts = 0
        while (!element.exists || !element.isHittable) && attempts < maxSwipes {
            app.swipeUp()
            attempts += 1
        }
    }

    private func captureScreenshot(app: XCUIApplication, name: String) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
