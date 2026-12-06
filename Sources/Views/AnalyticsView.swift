import Charts
import SwiftData
import SwiftUI

struct AnalyticsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Query private var subscriptions: [Subscription]

    let primaryCurrencyCode: String
    @StateObject private var viewModel = DashboardViewModel()
    @State private var selectedCategory: ServiceCategory?

    private var breakdown: [CategorySpend] {
        viewModel.categoryBreakdown(from: subscriptions, currencyCode: primaryCurrencyCode)
    }

    private var projection: [MonthlyProjectionPoint] {
        viewModel.sixMonthProjection(from: subscriptions, currencyCode: primaryCurrencyCode)
    }

    private var monthlyTotal: Double {
        viewModel.totalMonthlySpend(from: subscriptions, currencyCode: primaryCurrencyCode)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if breakdown.isEmpty {
                        emptyAnalyticsCard
                    } else {
                        donutChartCard
                        projectionChartCard
                        categoryBreakdownList
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(SubGuardTheme.pageBackground(for: colorScheme))
            .navigationTitle("Analíticas")
        }
    }

    private var donutChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Gasto por Categoría")
                .font(.headline.weight(.bold))

            ZStack {
                Chart(breakdown) { item in
                    SectorMark(
                        angle: .value("Mensual", item.monthlyTotal),
                        innerRadius: .ratio(0.62),
                        angularInset: 2.5
                    )
                    .cornerRadius(6)
                    .foregroundStyle(item.category.accentColor)
                    .opacity(selectedCategory == nil || selectedCategory == item.category ? 1.0 : 0.4)
                }
                .frame(height: 220)
                .accessibilityIdentifier("analyticsDonutChart")

                VStack(spacing: 2) {
                    Text(selectedCategory?.shortName ?? "Mensual")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    let focusAmount = selectedCategory.flatMap { cat in
                        breakdown.first(where: { $0.category == cat })?.monthlyTotal
                    } ?? monthlyTotal
                    Text(CurrencyConverter.format(focusAmount, currencyCode: primaryCurrencyCode))
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .monospacedDigit()
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 8)], spacing: 8) {
                ForEach(breakdown) { item in
                    Button {
                        HapticManager.selection()
                        withAnimation(.snappy) {
                            selectedCategory = selectedCategory == item.category ? nil : item.category
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(item.category.accentColor)
                                .frame(width: 9, height: 9)
                            Text(item.category.shortName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(Int(round(item.percentage)))%")
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(SubGuardTheme.secondarySurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }

    private var projectionChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Proyección Próximos 6 Meses")
                    .font(.headline.weight(.bold))
                Text("Cobros estimados según fechas de renovación")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Chart(projection) { point in
                BarMark(
                    x: .value("Mes", point.monthLabel),
                    y: .value("Gasto", point.projectedSpend)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [SubGuardTheme.accent, SubGuardTheme.indigo],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .cornerRadius(6)
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 190)
            .accessibilityIdentifier("analyticsProjectionChart")
        }
        .padding(18)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }

    private var categoryBreakdownList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Detalle Mensual")
                .font(.headline.weight(.bold))

            ForEach(breakdown) { item in
                HStack(spacing: 12) {
                    BrandBadge(iconName: item.category.iconName, color: item.category.accentColor, size: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.category.displayName)
                            .font(.subheadline.weight(.semibold))
                        Text("\(String(format: "%.1f", item.percentage))% del presupuesto")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(CurrencyConverter.format(item.monthlyTotal, currencyCode: primaryCurrencyCode))
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                }
                .padding(12)
                .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
            }
        }
    }

    private var emptyAnalyticsCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.pie.fill")
                .font(.system(size: 40))
                .foregroundStyle(SubGuardTheme.accent)
            Text("Sin datos para analizar")
                .font(.headline.weight(.bold))
            Text("Agrega suscripciones activas para visualizar gráficos por categoría y proyección semestral.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
    }
}
