import XCTest

final class SubGuardUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testBuyerJourneyFromOnboardingLightMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-clean", "-lightMode"]
        app.launch()

        // 0. Capture SpringBoard Home Screen showing installed SubGuard AppIcon
        XCUIDevice.shared.press(.home)
        sleep(1)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if !springboard.icons["SubGuard"].waitForExistence(timeout: 2) {
            springboard.swipeLeft()
            sleep(1)
        }
        captureScreenshot(app: springboard, name: "Light_00_HomeScreen_AppIcon")
        app.activate()

        // 1. Onboarding Step 1: Welcome + Live Search + Select Netflix
        let searchField = app.textFields["onboardingSearchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 8), "Onboarding search field should appear on clean launch")
        searchField.tap()
        searchField.typeText("Netflix")

        let netflixButton = app.buttons["onboardingService_netflix"]
        XCTAssertTrue(netflixButton.waitForExistence(timeout: 5) && netflixButton.isHittable, "Netflix service card must be filtered and hittable")
        captureScreenshot(app: app, name: "Light_01_Onboarding_Step1")
        netflixButton.tap()

        // 2. Onboarding Step 2: Price, Cycle & Live Yearly Calculation
        let yearlyEstimate = app.staticTexts["onboardingLiveYearlyEstimate"]
        XCTAssertTrue(yearlyEstimate.waitForExistence(timeout: 5), "Live yearly estimate must appear in Step 2")
        captureScreenshot(app: app, name: "Light_02_Onboarding_Step2")

        let nextStep2Button = app.buttons["onboardingNextStep2Button"]
        scrollToElement(nextStep2Button, in: app)
        XCTAssertTrue(nextStep2Button.waitForExistence(timeout: 5) && nextStep2Button.isHittable)
        nextStep2Button.tap()

        // 3. Onboarding Step 3: Exact Time, Lead Time & Tactile Quick Message Chips
        let sameDayLeadChip = app.buttons["onboardingLeadTime_0"]
        scrollToElement(sameDayLeadChip, in: app)
        if sameDayLeadChip.waitForExistence(timeout: 4) && sameDayLeadChip.isHittable {
            sameDayLeadChip.tap()
        }

        let quickChipCancel = app.buttons["quickMsgChip_cancel"]
        scrollToElement(quickChipCancel, in: app)
        XCTAssertTrue(quickChipCancel.waitForExistence(timeout: 4) && quickChipCancel.isHittable)
        quickChipCancel.tap()
        captureScreenshot(app: app, name: "Light_03_Onboarding_Step3")

        let saveActivateButton = app.buttons["onboardingSaveActivateButton"]
        scrollToElement(saveActivateButton, in: app)
        XCTAssertTrue(saveActivateButton.waitForExistence(timeout: 5) && saveActivateButton.isHittable)
        saveActivateButton.tap()

        // 4. Onboarding Step 4: Celebration & 3-Step Widget Tip
        let finishButton = app.buttons["onboardingFinishButton"]
        XCTAssertTrue(finishButton.waitForExistence(timeout: 8), "Step 4 celebration screen must appear after saving")
        captureScreenshot(app: app, name: "Light_04_Onboarding_Step4_WidgetTip")
        finishButton.tap()

        // 5. Dashboard Verification (Total + Confirmation Toast + Newly Created Card)
        let monthlyTotal = app.staticTexts["heroMonthlyTotal"]
        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 8), "Hero monthly total must appear on Dashboard")
        XCTAssertTrue(app.buttons["subscriptionCard_Netflix"].waitForExistence(timeout: 5), "Created Netflix subscription card must appear")
        captureScreenshot(app: app, name: "Light_05_Dashboard")

        // 6. Expanded Catalog Search (e.g., Cursor Pro from AI & Dev category)
        let addButton = app.buttons["addSubscriptionButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5) && addButton.isHittable)
        addButton.tap()

        XCTAssertTrue(app.buttons["customServiceButton"].waitForExistence(timeout: 5))
        let catalogSearch = app.searchFields["Buscar plataforma..."]
        if catalogSearch.waitForExistence(timeout: 4) && catalogSearch.isHittable {
            catalogSearch.tap()
            usleep(400_000)
            catalogSearch.typeText("Cursor")
        }

        let cursorRow = app.buttons["catalogService_cursor_pro"]
        scrollToElement(cursorRow, in: app, maxSwipes: 10)
        XCTAssertTrue(cursorRow.waitForExistence(timeout: 5) && cursorRow.isHittable, "Cursor Pro must exist in expanded catalog")
        captureScreenshot(app: app, name: "Light_06_ExpandedCatalog")
        cursorRow.tap()

        let saveButton = app.buttons["saveSubscriptionButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5) && saveButton.isHittable)
        saveButton.tap()

        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 6), "Should return to Dashboard after saving second subscription")

        // 7. Analytics Tab
        let analyticsTab = app.tabBars.buttons["Analíticas"]
        XCTAssertTrue(analyticsTab.waitForExistence(timeout: 5) && analyticsTab.isHittable)
        analyticsTab.tap()
        XCTAssertTrue(
            app.otherElements["analyticsDonutChart"].waitForExistence(timeout: 6)
            || app.staticTexts["Gasto por Categoría"].waitForExistence(timeout: 6)
        )
        captureScreenshot(app: app, name: "Light_07_Analytics")

        // 8. Settings Tab (Support + Replay Tutorial + Security)
        let settingsTab = app.tabBars.buttons["Ajustes"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 5) && settingsTab.isHittable)
        settingsTab.tap()
        XCTAssertTrue(app.switches["settingsFaceIDToggle"].waitForExistence(timeout: 5))
        let replayButton = app.buttons["settingsReplayOnboardingButton"]
        scrollToElement(replayButton, in: app)
        XCTAssertTrue(replayButton.exists, "Replay onboarding button must be present in Settings")
        XCTAssertTrue(app.buttons["settingsSupportButton"].exists, "Support button must be present in Settings")
        captureScreenshot(app: app, name: "Light_08_Settings")
    }

    func testExploreSampleAndEmptyStateDarkMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-clean", "-darkMode"]
        app.launch()

        // 1. Explore with Samples from Onboarding
        let exploreSampleButton = app.buttons["onboardingExploreSampleButton"]
        XCTAssertTrue(exploreSampleButton.waitForExistence(timeout: 8), "Explore with samples button must appear")
        exploreSampleButton.tap()

        let monthlyTotal = app.staticTexts["heroMonthlyTotal"]
        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 8), "Dashboard must load sample subscriptions")
        let chatGPTCard = app.buttons["subscriptionCard_ChatGPT Plus"]
        XCTAssertTrue(chatGPTCard.waitForExistence(timeout: 5) && chatGPTCard.isHittable)
        captureScreenshot(app: app, name: "Dark_01_Dashboard_Samples")

        // 2. Detail View (verify bottom actions aren't covered by TabBar)
        chatGPTCard.tap()
        let closeDetail = app.buttons["closeDetailButton"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5) && closeDetail.isHittable)
        let pauseButton = app.buttons["detailPauseButton"]
        scrollToElement(pauseButton, in: app)
        XCTAssertTrue(pauseButton.exists && pauseButton.isHittable, "Detail pause button must be hittable above TabBar")
        captureScreenshot(app: app, name: "Dark_02_Detail")
        closeDetail.tap()

        // 3. Analytics Dark Mode
        let analyticsTab = app.tabBars.buttons["Analíticas"]
        XCTAssertTrue(analyticsTab.waitForExistence(timeout: 5) && analyticsTab.isHittable)
        analyticsTab.tap()
        XCTAssertTrue(
            app.otherElements["analyticsDonutChart"].waitForExistence(timeout: 6)
            || app.staticTexts["Gasto por Categoría"].waitForExistence(timeout: 6)
        )
        captureScreenshot(app: app, name: "Dark_03_Analytics")

        // 4. Clear Samples -> Purposeful Empty State with Quick Add Shortcuts
        let homeTab = app.tabBars.buttons["Inicio"]
        XCTAssertTrue(homeTab.waitForExistence(timeout: 5) && homeTab.isHittable)
        homeTab.tap()

        let clearSamplesButton = app.buttons["clearSamplesButton"]
        scrollToElement(clearSamplesButton, in: app, maxSwipes: 2)
        XCTAssertTrue(clearSamplesButton.waitForExistence(timeout: 5) && clearSamplesButton.isHittable)
        clearSamplesButton.tap()

        let emptyState = app.otherElements["dashboardEmptyState"]
        let quickSpotify = app.buttons["quickAdd_spotify"]
        XCTAssertTrue(
            emptyState.waitForExistence(timeout: 6) || quickSpotify.waitForExistence(timeout: 6),
            "Purposeful Empty State with quick-add shortcuts must appear after clearing samples"
        )
        scrollToElement(quickSpotify, in: app, maxSwipes: 2)
        XCTAssertTrue(quickSpotify.exists, "Quick-add shortcut must be visible in Empty State")
        captureScreenshot(app: app, name: "Dark_04_EmptyState")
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
