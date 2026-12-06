import XCTest

final class SubGuardUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testBuyerJourneyFromOnboardingLightMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-clean", "-lightMode"]

        // Handle Calendar permission prompt if iOS displays one during EventKit export
        addUIInterruptionMonitor(withDescription: "Calendar Permission") { alert in
            let allowTitles = [
                "Allow", "Allow Full Access", "Add Events Only",
                "Permitir", "Permitir acceso completo", "Solo añadir eventos", "OK"
            ]
            for title in allowTitles {
                let btn = alert.buttons[title]
                if btn.exists {
                    btn.tap()
                    return true
                }
            }
            if alert.buttons.count > 0 {
                alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
                return true
            }
            return false
        }

        app.launch()

        // 0. Capture SpringBoard Home Screen showing the redesigned Neo-3D Calendar+$+Bell AppIcon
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
        XCTAssertTrue(searchField.waitForExistence(timeout: 8), "Onboarding search field must appear on clean launch")
        searchField.tap()
        searchField.typeText("Netflix")

        let netflixButton = app.buttons["onboardingService_netflix"]
        XCTAssertTrue(netflixButton.waitForExistence(timeout: 5) && netflixButton.isHittable)
        captureScreenshot(app: app, name: "Light_01_Onboarding_Step1")
        netflixButton.tap()

        // 2. Onboarding Step 2: Price decimalPad + Verify "Listo" toolbar dismisses keyboard
        let priceField = app.textFields["onboardingPriceField"]
        XCTAssertTrue(priceField.waitForExistence(timeout: 5), "Price field must appear in Step 2")
        priceField.tap()

        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 5), "Numeric keyboard must appear when tapping price")
        priceField.typeText("9")

        let doneToolbarButton = app.buttons["keyboardDoneButton"]
        XCTAssertTrue(doneToolbarButton.waitForExistence(timeout: 4) && doneToolbarButton.isHittable, "Native 'Listo' button must appear above decimal keyboard")
        captureScreenshot(app: app, name: "Light_02_Onboarding_Step2_Keyboard")
        doneToolbarButton.tap()

        XCTAssertTrue(waitForKeyboardDismissal(in: app, timeout: 4), "Tapping 'Listo' must dismiss the numeric keyboard cleanly")

        let nextStep2Button = app.buttons["onboardingNextStep2Button"]
        scrollToElement(nextStep2Button, in: app)
        XCTAssertTrue(nextStep2Button.waitForExistence(timeout: 5) && nextStep2Button.isHittable)
        nextStep2Button.tap()

        // 3. Onboarding Step 3: Exact Time, Lead Time & Quick Chips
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
        XCTAssertTrue(finishButton.waitForExistence(timeout: 8))
        captureScreenshot(app: app, name: "Light_04_Onboarding_Step4_WidgetTip")
        finishButton.tap()

        // 5. Dashboard Verification
        let monthlyTotal = app.staticTexts["heroMonthlyTotal"]
        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 8))
        let netflixCard = app.buttons["subscriptionCard_Netflix"]
        XCTAssertTrue(netflixCard.waitForExistence(timeout: 5))
        captureScreenshot(app: app, name: "Light_05_Dashboard")

        // 6. Test EventKit Calendar Export inside SubscriptionDetailView
        netflixCard.tap()
        let calendarButton = app.buttons["detailAddToCalendarButton"]
        scrollToElement(calendarButton, in: app)
        XCTAssertTrue(calendarButton.waitForExistence(timeout: 5) && calendarButton.isHittable)
        calendarButton.tap()

        // Handle SpringBoard Calendar permission alert if present on iOS 17-27+
        let calStatus = app.descendants(matching: .any)["detailCalendarStatusMessage"]
        if !calStatus.waitForExistence(timeout: 2) {
            let sbAlert = springboard.alerts.firstMatch
            if sbAlert.waitForExistence(timeout: 3) {
                for title in ["Allow", "Allow Full Access", "Add Events Only", "Permitir", "OK"] {
                    let btn = sbAlert.buttons[title]
                    if btn.exists {
                        btn.tap()
                        break
                    }
                }
                if sbAlert.exists && sbAlert.buttons.count > 0 {
                    sbAlert.buttons.element(boundBy: sbAlert.buttons.count - 1).tap()
                }
            } else {
                app.tap()
            }
        }
        XCTAssertTrue(calStatus.waitForExistence(timeout: 8), "Calendar export must show clear confirmation or permission feedback")
        captureScreenshot(app: app, name: "Light_06_CalendarExport")
        app.buttons["closeDetailButton"].tap()

        // 7. Expanded Catalog + Verify Tap-Outside Keyboard Dismissal in AddEditSubscriptionView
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
        XCTAssertTrue(cursorRow.waitForExistence(timeout: 5) && cursorRow.isHittable)
        captureScreenshot(app: app, name: "Light_07_ExpandedCatalog")
        cursorRow.tap()

        let formPriceField = app.textFields["subscriptionPriceField"]
        scrollToElement(formPriceField, in: app)
        XCTAssertTrue(formPriceField.waitForExistence(timeout: 5) && formPriceField.isHittable)
        formPriceField.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 4), "Keyboard must open on form price field")

        // Tap outside on static section header ("Facturación") to verify global tap-outside dismissal
        let sectionHeader = app.staticTexts["Facturación"]
        if sectionHeader.exists && sectionHeader.isHittable {
            sectionHeader.tap()
        } else {
            app.buttons["keyboardDoneButton"].tap()
        }
        XCTAssertTrue(waitForKeyboardDismissal(in: app, timeout: 4), "Tapping outside price field must dismiss decimalPad keyboard")

        let saveButton = app.buttons["saveSubscriptionButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5) && saveButton.isHittable)
        saveButton.tap()
        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 6))

        // 8. Analytics Tab
        let analyticsTab = app.tabBars.buttons["Analíticas"]
        XCTAssertTrue(analyticsTab.waitForExistence(timeout: 5) && analyticsTab.isHittable)
        analyticsTab.tap()
        XCTAssertTrue(
            app.otherElements["analyticsDonutChart"].waitForExistence(timeout: 6)
            || app.staticTexts["Gasto por Categoría"].waitForExistence(timeout: 6)
        )
        captureScreenshot(app: app, name: "Light_08_Analytics")

        // 9. Settings Tab: Trigger "Probar Notificación" & Verify Live 5s Countdown -> "¡Enviada!"
        let settingsTab = app.tabBars.buttons["Ajustes"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 5) && settingsTab.isHittable)
        settingsTab.tap()
        XCTAssertTrue(app.switches["settingsFaceIDToggle"].waitForExistence(timeout: 5))

        let testNotificationBtn = app.buttons["settingsTestNotificationButton"]
        scrollToElement(testNotificationBtn, in: app)
        XCTAssertTrue(testNotificationBtn.waitForExistence(timeout: 5) && testNotificationBtn.isHittable)
        testNotificationBtn.tap()

        let countdownText = app.descendants(matching: .any)["settingsTestCountdownText"]
        XCTAssertTrue(countdownText.waitForExistence(timeout: 4), "Live 5-second countdown text must appear when tapping Probar Notificación")
        captureScreenshot(app: app, name: "Light_09_Settings_CountdownLive")

        let countdownDone = app.descendants(matching: .any)["settingsTestCountdownDone"]
        XCTAssertTrue(countdownDone.waitForExistence(timeout: 8), "Live countdown must reach '¡Enviada!' after 5 seconds")
        captureScreenshot(app: app, name: "Light_10_Settings_NotificationSent")
    }

    func testExploreSampleAndEmptyStateDarkMode() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-clean", "-darkMode"]
        app.launch()

        let exploreSampleButton = app.buttons["onboardingExploreSampleButton"]
        XCTAssertTrue(exploreSampleButton.waitForExistence(timeout: 8))
        exploreSampleButton.tap()

        let monthlyTotal = app.staticTexts["heroMonthlyTotal"]
        XCTAssertTrue(monthlyTotal.waitForExistence(timeout: 8))
        let chatGPTCard = app.buttons["subscriptionCard_ChatGPT Plus"]
        XCTAssertTrue(chatGPTCard.waitForExistence(timeout: 5) && chatGPTCard.isHittable)
        captureScreenshot(app: app, name: "Dark_01_Dashboard_Samples")

        chatGPTCard.tap()
        let closeDetail = app.buttons["closeDetailButton"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5) && closeDetail.isHittable)
        let pauseButton = app.buttons["detailPauseButton"]
        scrollToElement(pauseButton, in: app)
        XCTAssertTrue(pauseButton.exists && pauseButton.isHittable)
        captureScreenshot(app: app, name: "Dark_02_Detail")
        closeDetail.tap()

        let analyticsTab = app.tabBars.buttons["Analíticas"]
        XCTAssertTrue(analyticsTab.waitForExistence(timeout: 5) && analyticsTab.isHittable)
        analyticsTab.tap()
        XCTAssertTrue(
            app.otherElements["analyticsDonutChart"].waitForExistence(timeout: 6)
            || app.staticTexts["Gasto por Categoría"].waitForExistence(timeout: 6)
        )
        captureScreenshot(app: app, name: "Dark_03_Analytics")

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
            emptyState.waitForExistence(timeout: 6) || quickSpotify.waitForExistence(timeout: 6)
        )
        scrollToElement(quickSpotify, in: app, maxSwipes: 2)
        XCTAssertTrue(quickSpotify.exists)
        captureScreenshot(app: app, name: "Dark_04_EmptyState")
    }

    private func waitForKeyboardDismissal(in app: XCUIApplication, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if !app.keyboards.firstMatch.exists {
                return true
            }
            usleep(150_000)
        }
        return !app.keyboards.firstMatch.exists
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
