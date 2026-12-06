import SwiftData
import XCTest
@testable import SubGuard

@MainActor
final class SubGuardTests: XCTestCase {
    func testWidgetLoadsNewlyCreatedSubscriptionsFromSwiftData() throws {
        let container = SharedModelContainer.makeContainer(isUITesting: true)
        let context = container.mainContext

        let now = Date()
        let cal = Calendar.current
        let netflix = Subscription(
            name: "Netflix",
            serviceKey: "netflix",
            price: 15.49,
            currencyCode: "USD",
            billingCycle: .monthly,
            nextBillingDate: cal.date(byAdding: .day, value: 2, to: now) ?? now,
            status: .active,
            category: .streaming,
            colorHex: "#E50914",
            iconName: "play.rectangle.fill"
        )
        let cursor = Subscription(
            name: "Cursor Pro",
            serviceKey: "cursor_pro",
            price: 20.00,
            currencyCode: "USD",
            billingCycle: .monthly,
            nextBillingDate: cal.date(byAdding: .day, value: 5, to: now) ?? now,
            status: .active,
            category: .ai,
            colorHex: "#1E293B",
            iconName: "terminal.fill"
        )

        context.insert(netflix)
        context.insert(cursor)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Subscription>())
        let snapshot = SubGuardWidgetSnapshotBuilder.buildSnapshot(
            from: fetched,
            currencyCode: "USD",
            referenceDate: now
        )

        XCTAssertEqual(snapshot.activeCount, 2)
        XCTAssertEqual(snapshot.monthlyTotalFormatted, "$35.49")
        XCTAssertEqual(snapshot.upcomingItems.first?.name, "Netflix")
        XCTAssertEqual(snapshot.upcomingItems.last?.name, "Cursor Pro")
        XCTAssertEqual(snapshot.upcomingItems.first?.deepLinkURL.absoluteString, "subguard://subscription/\(netflix.id.uuidString)")
    }

    func testServiceCatalogCompletenessAndCycles() {
        XCTAssertGreaterThanOrEqual(ServiceCatalog.all.count, 80)
        let keys = Set(ServiceCatalog.all.map(\.key))
        XCTAssertEqual(keys.count, ServiceCatalog.all.count, "All ServiceCatalog keys must be unique")

        let customDays = 14
        let expectedMultiplier = (365.0 / Double(customDays)) / 12.0
        XCTAssertEqual(BillingCycle.custom.monthlyMultiplier(customDays: customDays), expectedMultiplier, accuracy: 0.0001)
    }
}
