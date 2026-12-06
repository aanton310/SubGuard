import AppIntents
import SwiftData
import SwiftUI
import WidgetKit

struct RefreshWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Actualizar SubGuard"
    static var description = IntentDescription("Actualiza la información del widget de suscripciones.")

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct SubGuardWidgetItem: Identifiable {
    let id: UUID
    let name: String
    let formattedPrice: String
    let countdown: String
    let colorHex: String
    let iconName: String
    let isFreeTrial: Bool
    let daysRemaining: Int
}

struct SubGuardEntry: TimelineEntry {
    let date: Date
    let monthlyTotalFormatted: String
    let activeCount: Int
    let upcomingItems: [SubGuardWidgetItem]
}

struct SubGuardProvider: TimelineProvider {
    func placeholder(in context: Context) -> SubGuardEntry {
        sampleEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (SubGuardEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SubGuardEntry>) -> Void) {
        let entry = loadEntry()
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry() -> SubGuardEntry {
        let container = SharedModelContainer.makeContainer()
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<Subscription>()
        let all = (try? context.fetch(descriptor)) ?? []
        let active = all
            .filter { $0.status == .active }
            .sorted { $0.effectiveRenewalDate() < $1.effectiveRenewalDate() }

        if active.isEmpty {
            return SubGuardEntry(
                date: Date(),
                monthlyTotalFormatted: CurrencyConverter.format(0, currencyCode: currentCurrencyCode()),
                activeCount: 0,
                upcomingItems: []
            )
        }

        let currencyCode = currentCurrencyCode()
        let monthly = active.reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
        let items = active.prefix(3).map { sub in
            SubGuardWidgetItem(
                id: sub.id,
                name: sub.name,
                formattedPrice: sub.formattedPrice,
                countdown: sub.countdownLabel(),
                colorHex: sub.colorHex,
                iconName: sub.iconName,
                isFreeTrial: sub.isFreeTrial,
                daysRemaining: sub.daysUntilRenewal()
            )
        }

        return SubGuardEntry(
            date: Date(),
            monthlyTotalFormatted: CurrencyConverter.format(monthly, currencyCode: currencyCode),
            activeCount: active.count,
            upcomingItems: items
        )
    }

    private func currentCurrencyCode() -> String {
        SharedModelContainer.sharedDefaults()
            .string(forKey: AppGroupConstants.primaryCurrencyKey) ?? CurrencyCode.usd.rawValue
    }

    private func sampleEntry() -> SubGuardEntry {
        SubGuardEntry(
            date: Date(),
            monthlyTotalFormatted: "$57.14",
            activeCount: 5,
            upcomingItems: [
                SubGuardWidgetItem(
                    id: UUID(),
                    name: "ChatGPT Plus",
                    formattedPrice: "$20.00",
                    countdown: "Mañana",
                    colorHex: "#10A37F",
                    iconName: "brain.head.profile",
                    isFreeTrial: true,
                    daysRemaining: 1
                ),
                SubGuardWidgetItem(
                    id: UUID(),
                    name: "Netflix",
                    formattedPrice: "$15.49",
                    countdown: "En 3 días",
                    colorHex: "#E50914",
                    iconName: "play.rectangle.fill",
                    isFreeTrial: false,
                    daysRemaining: 3
                ),
                SubGuardWidgetItem(
                    id: UUID(),
                    name: "Spotify",
                    formattedPrice: "$11.99",
                    countdown: "En 1 semana",
                    colorHex: "#1DB954",
                    iconName: "waveform",
                    isFreeTrial: false,
                    daysRemaining: 7
                )
            ]
        )
    }
}

struct SubGuardWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SubGuardEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .accessoryRectangular:
            lockScreenRectangularView
        case .accessoryCircular:
            lockScreenCircularView
        default:
            smallView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SubGuard")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(intent: RefreshWidgetIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color(hex: "#38BDF8"))
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Mensual")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(entry.monthlyTotalFormatted)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
            }

            Spacer()

            if let next = entry.upcomingItems.first {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color(hex: next.colorHex))
                        .frame(width: 4, height: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(next.name)
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
                        Text("\(next.countdown) · \(next.formattedPrice)")
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            } else {
                Text("Sin cobros próximos")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(2)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(Color(hex: "#38BDF8"))
                    Text("SubGuard")
                        .font(.caption.weight(.bold))
                }

                Spacer()

                Text("Gasto mensual")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(entry.monthlyTotalFormatted)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                Text("\(entry.activeCount) activas")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 120, alignment: .leading)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Próximas renovaciones")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(intent: RefreshWidgetIntent()) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color(hex: "#38BDF8"))
                    }
                    .buttonStyle(.plain)
                }

                if entry.upcomingItems.isEmpty {
                    Spacer()
                    Text("No tienes suscripciones activas.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                } else {
                    ForEach(entry.upcomingItems) { item in
                        HStack(spacing: 8) {
                            Image(systemName: item.iconName)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 22, height: 22)
                                .background(Color(hex: item.colorHex), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            Text(item.name)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Spacer()
                            Text(item.countdown)
                                .font(.caption2)
                                .foregroundStyle(item.isFreeTrial ? .orange : .secondary)
                            Text(item.formattedPrice)
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .padding(2)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var lockScreenRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: "bell.badge.fill")
                Text("SubGuard · \(entry.monthlyTotalFormatted)/m")
                    .font(.caption2.weight(.bold))
            }
            if let next = entry.upcomingItems.first {
                Text("\(next.name) · \(next.formattedPrice)")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text("Vence: \(next.countdown)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("Sin renovaciones próximas")
                    .font(.caption2)
            }
        }
        .containerBackground(.clear, for: .widget)
    }

    private var lockScreenCircularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                if let next = entry.upcomingItems.first {
                    Text("\(max(next.daysRemaining, 0))d")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                    Text(next.name.prefix(5))
                        .font(.system(size: 9, weight: .medium))
                } else {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.title3)
                }
            }
        }
        .containerBackground(.clear, for: .widget)
    }
}

@main
struct SubGuardWidget: Widget {
    let kind: String = "SubGuardWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SubGuardProvider()) { entry in
            SubGuardWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("SubGuard")
        .description("Consulta tu gasto mensual y próximas renovaciones.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}
