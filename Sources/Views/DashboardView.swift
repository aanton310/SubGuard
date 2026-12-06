import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var subscriptions: [Subscription]

    @Binding var primaryCurrencyCode: String
    @StateObject private var viewModel = DashboardViewModel()

    @State private var showAddFlow = false
    @State private var selectedSubscription: Subscription?
    @Namespace private var heroNamespace

    private var filtered: [Subscription] {
        viewModel.filteredSubscriptions(from: subscriptions)
    }

    private var activeSubs: [Subscription] {
        viewModel.activeSubscriptions(from: subscriptions)
    }

    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 18) {
                        HeroSummaryCard(
                            monthlyTotal: viewModel.totalMonthlySpend(from: subscriptions, currencyCode: primaryCurrencyCode),
                            yearlyTotal: viewModel.totalYearlySpend(from: subscriptions, currencyCode: primaryCurrencyCode),
                            activeCount: activeSubs.count,
                            upcoming7DaysCount: viewModel.upcomingCountWithin7Days(from: subscriptions),
                            freeTrialCount: viewModel.freeTrialCount(from: subscriptions),
                            primaryCurrencyCode: $primaryCurrencyCode
                        )

                        scopeAndCategorySection

                        if filtered.isEmpty {
                            emptyStateView
                        } else {
                            LazyVStack(spacing: 12) {
                                HStack {
                                    Text(viewModel.scope == .active ? "Próximas a vencer" : "Suscripciones anteriores")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("\(filtered.count)")
                                        .font(.caption.weight(.bold))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(SubGuardTheme.secondarySurface(for: colorScheme), in: Capsule())
                                }

                                ForEach(filtered) { sub in
                                    Button {
                                        HapticManager.impact(.light)
                                        withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                                            selectedSubscription = sub
                                        }
                                    } label: {
                                        SubscriptionRowCard(
                                            subscription: sub,
                                            primaryCurrencyCode: primaryCurrencyCode,
                                            namespace: heroNamespace
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("subscriptionCard_\(sub.name)")
                                    .contextMenu {
                                        contextMenuItems(for: sub)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .background(SubGuardTheme.pageBackground(for: colorScheme))
                .navigationTitle("SubGuard")
                .searchable(text: $viewModel.searchText, prompt: "Buscar suscripción...")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            HapticManager.impact(.light)
                            showAddFlow = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(SubGuardTheme.accent)
                        }
                        .accessibilityIdentifier("addSubscriptionButton")
                        .accessibilityLabel("Agregar suscripción")
                    }
                }
                .sheet(isPresented: $showAddFlow) {
                    NavigationStack {
                        ServiceCatalogView(defaultCurrencyCode: primaryCurrencyCode) {
                            showAddFlow = false
                        }
                    }
                }
            }

            if let detailSub = selectedSubscription {
                SubscriptionDetailView(
                    subscription: detailSub,
                    primaryCurrencyCode: primaryCurrencyCode,
                    namespace: heroNamespace,
                    onUpdateStatus: { status in
                        viewModel.updateStatus(detailSub, to: status, context: modelContext)
                    },
                    onDelete: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.88)) {
                            selectedSubscription = nil
                        }
                        viewModel.delete(detailSub, context: modelContext)
                    },
                    onClose: {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                            selectedSubscription = nil
                        }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(10)
            }
        }
    }

    private var scopeAndCategorySection: some View {
        VStack(spacing: 12) {
            Picker("Vista", selection: $viewModel.scope) {
                ForEach(DashboardScope.allCases) { scope in
                    Text(scope.rawValue).tag(scope)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("dashboardScopePicker")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(title: "Todas", icon: "line.3.horizontal.decrease.circle", category: nil)
                        .accessibilityIdentifier("categoryChip_all")

                    ForEach(ServiceCategory.allCases) { category in
                        categoryChip(title: category.shortName, icon: category.iconName, category: category)
                            .accessibilityIdentifier("categoryChip_\(category.rawValue)")
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func categoryChip(title: String, icon: String, category: ServiceCategory?) -> some View {
        let isSelected = viewModel.selectedCategory == category
        return Button {
            HapticManager.selection()
            withAnimation(.snappy) {
                viewModel.selectedCategory = category
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                isSelected
                    ? AnyShapeStyle(category?.accentColor ?? SubGuardTheme.indigo)
                    : AnyShapeStyle(SubGuardTheme.cardBackground(for: colorScheme)),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        isSelected ? Color.clear : SubGuardTheme.cardBorder(for: colorScheme),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: viewModel.scope == .active ? "shield.checkered" : "archivebox")
                .font(.system(size: 42))
                .foregroundStyle(SubGuardTheme.accent)

            Text(viewModel.scope == .active ? "Sin suscripciones activas" : "Historial vacío")
                .font(.headline.weight(.bold))

            Text(
                viewModel.scope == .active
                    ? "Agrega tu primera suscripción o carga ejemplos para explorar SubGuard."
                    : "Las suscripciones pausadas, canceladas o archivadas aparecerán aquí."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            if viewModel.scope == .active && subscriptions.isEmpty {
                HStack(spacing: 12) {
                    Button("Agregar ahora") {
                        showAddFlow = true
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Cargar ejemplos") {
                        PreviewData.seedIfEmpty(into: modelContext)
                        HapticManager.notify(.success)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func contextMenuItems(for sub: Subscription) -> some View {
        if sub.status == .active {
            Button {
                viewModel.updateStatus(sub, to: .paused, context: modelContext)
            } label: {
                Label("Pausar", systemImage: "pause.circle")
            }
            Button {
                viewModel.updateStatus(sub, to: .cancelled, context: modelContext)
            } label: {
                Label("Marcar como Cancelada", systemImage: "xmark.octagon")
            }
        } else {
            Button {
                viewModel.updateStatus(sub, to: .active, context: modelContext)
            } label: {
                Label("Reactivar", systemImage: "arrow.uturn.left.circle")
            }
        }
        Button(role: .destructive) {
            viewModel.delete(sub, context: modelContext)
        } label: {
            Label("Eliminar", systemImage: "trash")
        }
    }
}
