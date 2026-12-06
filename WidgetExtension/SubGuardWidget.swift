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
    let renewalDateShort: String
    let colorHex: String
    let iconName: String
    let isFreeTrial: Bool
    let daysRemaining: Int
    let cycleProgress: Double

    var deepLinkURL: URL {
        URL(string: "subguard://subscription/\(id.uuidString)")!
    }
}

struct SubGuardEntry: TimelineEntry {
    let date: Date
    let monthlyTotalFormatted: String
    let yearlyTotalFormatted: String
    let activeCount: Int
    let upcomingItems: [SubGuardWidgetItem]
    let averageCycleProgress: Double
}

struct SubGuardProvider: TimelineProvider {
    func placeholder(in context: Context) -> SubGuardEntry {
        sampleEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (SubGuardEntry) -> Void) {
        if context.isPreview {
            completion(sampleEntry())
        } else {
            completion(loadEntry())
        }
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

        let currencyCode = currentCurrencyCode()
        if active.isEmpty {
            return SubGuardEntry(
                date: Date(),
                monthlyTotalFormatted: CurrencyConverter.format(0, currencyCode: currencyCode),
                yearlyTotalFormatted: CurrencyConverter.format(0, currencyCode: currencyCode),
                activeCount: 0,
                upcomingItems: [],
                averageCycleProgress: 0.0
            )
        }

        let monthly = active.reduce(0.0) { $0 + $1.monthlyEquivalent(in: currencyCode) }
        let yearly = active.reduce(0.0) { $0 + $1.yearlyEquivalent(in: currencyCode) }
        let avgProgress = active.reduce(0.0) { $0 + $1.cycleProgress() } / Double(active.count)

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "es_ES")
        dateFormatter.dateFormat = "d MMM"

        let items = active.prefix(5).map { sub in
            let days = sub.daysUntilRenewal()
            let label: String
            if days <= 0 {
                label = "HOY"
            } else if days == 1 {
                label = "Vence mañana"
            } else {
                label = sub.countdownLabel()
            }

            return SubGuardWidgetItem(
                id: sub.id,
                name: sub.name,
                formattedPrice: sub.formattedPrice,
                countdown: label,
                renewalDateShort: dateFormatter.string(from: sub.effectiveRenewalDate()),
                colorHex: sub.colorHex,
                iconName: sub.iconName,
                isFreeTrial: sub.isFreeTrial,
                daysRemaining: days,
                cycleProgress: sub.cycleProgress()
            )
        }

        return SubGuardEntry(
            date: Date(),
            monthlyTotalFormatted: CurrencyConverter.format(monthly, currencyCode: currencyCode),
            yearlyTotalFormatted: CurrencyConverter.format(yearly, currencyCode: currencyCode),
            activeCount: active.count,
            upcomingItems: items,
            averageCycleProgress: avgProgress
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
            yearlyTotalFormatted: "$685.63",
            activeCount: 5,
            upcomingItems: [
                SubGuardWidgetItem(id: UUID(), name: "ChatGPT Plus", formattedPrice: "$20.00", countdown: "HOY", renewalDateShort: "6 dic", colorHex: "#10A37F", iconName: "brain.head.profile", isFreeTrial: true, daysRemaining: 0, cycleProgress: 0.96),
                SubGuardWidgetItem(id: UUID(), name: "Netflix", formattedPrice: "$15.49", countdown: "Vence mañana", renewalDateShort: "7 dic", colorHex: "#E50914", iconName: "play.rectangle.fill", isFreeTrial: false, daysRemaining: 1, cycleProgress: 0.92),
                SubGuardWidgetItem(id: UUID(), name: "Spotify", formattedPrice: "$11.99", countdown: "En 5 días", renewalDateShort: "11 dic", colorHex: "#1DB954", iconName: "waveform", isFreeTrial: false, daysRemaining: 5, cycleProgress: 0.83),
                SubGuardWidgetItem(id: UUID(), name: "PlayStation Plus", formattedPrice: "$79.99", countdown: "En 2 semanas", renewalDateShort: "20 dic", colorHex: "#003791", iconName: "playstation.logo", isFreeTrial: false, daysRemaining: 14, cycleProgress: 0.96),
                SubGuardWidgetItem(id: UUID(), name: "iCloud+", formattedPrice: "$2.99", countdown: "En 3 semanas", renewalDateShort: "27 dic", colorHex: "#3693F3", iconName: "icloud.fill", isFreeTrial: false, daysRemaining: 21, cycleProgress: 0.30)
            ],
            averageCycleProgress: 0.79
        )
    }
}

struct SubGuardWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SubGuardEntry

    private let addURL = URL(string: "subguard://add")!

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .systemLarge:
            largeView
        case .accessoryRectangular:
            lockScreenRectangularView
        case .accessoryCircular:
            lockScreenCircularView
        default:
            smallView
        }
    }

    private var smallView: some View {
        Group {
            if let next = entry.upcomingItems.first {
                let isUrgentRed = next.daysRemaining <= 0 || (next.isFreeTrial && next.daysRemaining <= 2)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: next.iconName)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color(hex: next.colorHex), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        Spacer()
                        Text(next.countdown)
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundStyle(isUrgentRed ? .white : Color(hex: next.colorHex))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                isUrgentRed ? Color.red : Color(hex: next.colorHex).opacity(0.16),
                                in: Capsule()
                            )
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 2) {
                        Text(next.name)
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                        Text(next.formattedPrice)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .monospacedDigit()
                    }

                    HStack {
                        Text("Total mes: \(entry.monthlyTotalFormatted)")
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .widgetURL(next.deepLinkURL)
            } else {
                emptyWidgetCard(compact: true)
                    .widgetURL(addURL)
            }
        }
        .padding(2)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var mediumView: some View {
        Group {
            if entry.upcomingItems.isEmpty {
                emptyWidgetCard(compact: false)
                    .widgetURL(addURL)
            } else {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundStyle(Color(hex: "#38BDF8"))
                            Text("SubGuard")
                                .font(.caption.weight(.bold))
                        }

                        Spacer()

                        Text("Gasto Mensual")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(entry.monthlyTotalFormatted)
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .minimumScaleFactor(0.72)
                            .lineLimit(1)
                        Text("\(entry.activeCount) activas")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: 118, alignment: .leading)

                    Divider()

                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text("Próximas 3")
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

                        ForEach(entry.upcomingItems.prefix(3)) { item in
                            Link(destination: item.deepLinkURL) {
                                widgetSubscriptionRow(item: item)
                            }
                        }
                    }
                }
            }
        }
        .padding(2)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var largeView: some View {
        Group {
            if entry.upcomingItems.isEmpty {
                emptyWidgetCard(compact: false)
                    .widgetURL(addURL)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Gasto Mensual Total")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(entry.monthlyTotalFormatted)
                                .font(.system(.title, design: .rounded).weight(.bold))
                                .monospacedDigit()
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Anual")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(entry.yearlyTotalFormatted)
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: min(max(entry.averageCycleProgress, 0.05), 1.0))
                            .tint(Color(hex: "#38BDF8"))
                        HStack {
                            Text("Ciclo mensual activo · \(entry.activeCount) suscripciones")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button(intent: RefreshWidgetIntent()) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Color(hex: "#38BDF8"))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider()

                    VStack(spacing: 9) {
                        ForEach(entry.upcomingItems.prefix(5)) { item in
                            Link(destination: item.deepLinkURL) {
                                widgetSubscriptionRow(item: item, showDate: true)
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    Link(destination: addURL) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Añadir suscripción")
                                .font(.caption.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                        }
                        .foregroundStyle(Color(hex: "#38BDF8"))
                    }
                }
            }
        }
        .padding(4)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private func widgetSubscriptionRow(item: SubGuardWidgetItem, showDate: Bool = false) -> some View {
        HStack(spacing: 8) {
            Image(systemName: item.iconName)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color(hex: item.colorHex), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text(item.name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if showDate {
                    Text("\(item.renewalDateShort) · \(item.countdown)")
                        .font(.system(size: 10))
                        .foregroundStyle(item.daysRemaining <= 0 ? .red : .secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            if !showDate {
                Text(item.countdown)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(item.daysRemaining <= 0 ? .red : (item.isFreeTrial ? .orange : .secondary))
                    .lineLimit(1)
            }
            Text(item.formattedPrice)
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .layoutPriority(1)
                .foregroundStyle(.primary)
        }
    }

    private func emptyWidgetCard(compact: Bool) -> some View {
        VStack(alignment: compact ? .leading : .center, spacing: 8) {
            Image(systemName: "plus.circle.fill")
                .font(compact ? .title2 : .largeTitle)
                .foregroundStyle(Color(hex: "#38BDF8"))
            Text("Registra tu primera suscripción")
                .font(compact ? .caption.weight(.bold) : .subheadline.weight(.bold))
                .multilineTextAlignment(compact ? .leading : .center)
            Text("Toca aquí para empezar en 15 segundos")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(compact ? .leading : .center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: compact ? .leading : .center)
    }

    private var lockScreenRectangularView: some View {
        Group {
            if let next = entry.upcomingItems.first {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Image(systemName: "bell.badge.fill")
                        Text("SubGuard · \(entry.monthlyTotalFormatted)/m")
                            .font(.caption2.weight(.bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Text("\(next.name) · \(next.formattedPrice)")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Text("\(next.countdown) (\(next.renewalDateShort))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .widgetURL(next.deepLinkURL)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SubGuard")
                        .font(.caption.weight(.bold))
                    Text("Toca para añadir tu 1.ª suscripción")
                        .font(.caption2)
                }
                .widgetURL(addURL)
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
                    Image(systemName: "plus")
                        .font(.title3)
                }
            }
        }
        .widgetURL(entry.upcomingItems.first?.deepLinkURL ?? addURL)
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
        .description("Consulta tu gasto mensual y próximas renovaciones al instante.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular])
    }
}
