import SwiftUI

struct HeroSummaryCard: View {
    let monthlyTotal: Double
    let yearlyTotal: Double
    let activeCount: Int
    let upcoming7DaysCount: Int
    let freeTrialCount: Int
    @Binding var primaryCurrencyCode: String

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: colorScheme == .dark
                            ? [Color(hex: "#0F172A"), Color(hex: "#1E1B4B"), Color(hex: "#0C4A6E")]
                            : [Color(hex: "#1E293B"), Color(hex: "#312E81"), Color(hex: "#0369A1")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(Color(hex: "#38BDF8").opacity(0.28))
                .frame(width: 170, height: 170)
                .blur(radius: 36)
                .offset(x: 110, y: -55)

            Circle()
                .fill(Color(hex: "#818CF8").opacity(0.25))
                .frame(width: 150, height: 150)
                .blur(radius: 34)
                .offset(x: -115, y: 65)

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Gasto Mensual Estimado")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white.opacity(0.78))
                        Text(CurrencyConverter.format(monthlyTotal, currencyCode: primaryCurrencyCode))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.75)
                            .lineLimit(1)
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .accessibilityIdentifier("heroMonthlyTotal")
                    }

                    Spacer(minLength: 8)

                    Menu {
                        ForEach(CurrencyCode.allCases) { currency in
                            Button {
                                primaryCurrencyCode = currency.rawValue
                                HapticManager.selection()
                            } label: {
                                HStack {
                                    Text(currency.displayName)
                                    if currency.rawValue == primaryCurrencyCode {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(primaryCurrencyCode)
                                .font(.caption.weight(.bold))
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.16), in: Capsule())
                        .overlay(
                            Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1)
                        )
                    }
                    .accessibilityIdentifier("heroCurrencyPicker")
                }

                Divider()
                    .overlay(.white.opacity(0.16))

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        yearlyColumn
                        Spacer(minLength: 8)
                        pillsRow
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        yearlyColumn
                        pillsRow
                    }
                }
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.5 : 0.16), radius: 16, y: 8)
    }

    private var yearlyColumn: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Proyección Anual")
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.72))
            Text(CurrencyConverter.format(yearlyTotal, currencyCode: primaryCurrencyCode))
                .font(.headline.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundStyle(.white)
                .accessibilityIdentifier("heroYearlyTotal")
        }
    }

    private var pillsRow: some View {
        HStack(spacing: 6) {
            summaryPill(
                icon: "square.stack.3d.up.fill",
                text: "\(activeCount) activas",
                tint: .white.opacity(0.16)
            )
            if upcoming7DaysCount > 0 {
                summaryPill(
                    icon: "bell.badge.fill",
                    text: "\(upcoming7DaysCount) próx.",
                    tint: Color(hex: "#38BDF8").opacity(0.32)
                )
            }
            if freeTrialCount > 0 {
                summaryPill(
                    icon: "exclamationmark.triangle.fill",
                    text: "\(freeTrialCount) trial",
                    tint: Color.orange.opacity(0.38)
                )
            }
        }
    }

    private func summaryPill(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2.weight(.bold))
            Text(text)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint, in: Capsule())
    }
}
