import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var subscriptions: [Subscription]

    @Binding var primaryCurrencyCode: String
    @Binding var deepLinkedSubscriptionID: UUID?
    @Binding var deepLinkOpenAdd: Bool
    @Binding var externalToastPayload: (Subscription, NotificationScheduleOutcome)?

    @StateObject private var viewModel = DashboardViewModel()

    @State private var showAddFlow = false
    @State private var quickAddService: CatalogService?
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
                    VStack(spacing: 16) {
                        HeroSummaryCard(
                            monthlyTotal: viewModel.totalMonthlySpend(from: subscriptions, currencyCode: primaryCurrencyCode),
                            yearlyTotal: viewModel.totalYearlySpend(from: subscriptions, currencyCode: primaryCurrencyCode),
                            activeCount: activeSubs.count,
                            upcoming7DaysCount: viewModel.upcomingCountWithin7Days(from: subscriptions),
                            freeTrialCount: viewModel.freeTrialCount(from: subscriptions),
                            primaryCurrencyCode: $primaryCurrencyCode
                        )

                        if viewModel.hasSampleSubscriptions(in: subscriptions) {
                            sampleModeBanner
                        }

                        if !subscriptions.isEmpty {
                            scopeAndCategorySection
                        }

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
                    .padding(.bottom, 32)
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
                        ServiceCatalogView(defaultCurrencyCode: primaryCurrencyCode) { savedSub, outcome in
                            showAddFlow = false
                            viewModel.showConfirmationToast(for: savedSub, outcome: outcome)
                        }
                    }
                }
                .sheet(item: $quickAddService) { service in
                    NavigationStack {
                        AddEditSubscriptionView(
                            subscription: nil,
                            initialCatalogService: service,
                            defaultCurrencyCode: primaryCurrencyCode
                        ) { savedSub, outcome in
                            quickAddService = nil
                            viewModel.showConfirmationToast(for: savedSub, outcome: outcome)
                        }
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Cerrar") {
                                    quickAddService = nil
                                }
                            }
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
                    onEdited: { editedSub, outcome in
                        viewModel.showConfirmationToast(for: editedSub, outcome: outcome)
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

            if let toast = viewModel.saveToast {
                VStack {
                    Spacer()
                    ToastBannerView(toast: toast) {
                        viewModel.dismissToast()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 76)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(20)
            }
        }
        .onChange(of: deepLinkedSubscriptionID) { _, newID in
            guard let newID else { return }
            if let match = subscriptions.first(where: { $0.id == newID }) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                    selectedSubscription = match
                }
            }
            deepLinkedSubscriptionID = nil
        }
        .onChange(of: deepLinkOpenAdd) { _, shouldOpen in
            if shouldOpen {
                showAddFlow = true
                deepLinkOpenAdd = false
            }
        }
        .onAppear {
            if let payload = externalToastPayload {
                viewModel.showConfirmationToast(for: payload.0, outcome: payload.1)
                externalToastPayload = nil
            }
        }
    }

    private var sampleModeBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .foregroundStyle(.orange)
            Text("Explorando con datos de ejemplo")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer()
            Button {
                withAnimation(.snappy) {
                    viewModel.clearSamples(from: subscriptions, context: modelContext)
                }
            } label: {
                Text("Borrar ejemplos")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.red)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("clearSamplesButton")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1)
        )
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
        VStack(spacing: 16) {
            Image(systemName: viewModel.scope == .active ? "shield.checkered" : "archivebox")
                .font(.system(size: 40))
                .foregroundStyle(SubGuardTheme.accent)

            VStack(spacing: 4) {
                Text(subscriptions.isEmpty ? "Empieza en 3 segundos" : (viewModel.scope == .active ? "Sin coincidencias" : "Historial vacío"))
                    .font(.headline.weight(.bold))

                Text(
                    subscriptions.isEmpty
                        ? "Toca una plataforma popular para añadirla al instante o explora el catálogo completo."
                        : "Prueba limpiando los filtros o agrega una nueva suscripción."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }

            if subscriptions.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Accesos rápidos")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 8)], spacing: 8) {
                        ForEach(ServiceCatalog.quickStartServices) { service in
                            Button {
                                HapticManager.selection()
                                quickAddService = service
                            } label: {
                                HStack(spacing: 8) {
                                    BrandBadge(iconName: service.iconName, color: Color(hex: service.colorHex), size: 30)
                                    Text(service.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                    Image(systemName: "plus")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(SubGuardTheme.accent)
                                }
                                .padding(8)
                                .background(SubGuardTheme.secondarySurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("quickAdd_\(service.key)")
                        }
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        showAddFlow = true
                    } label: {
                        Label("Catálogo (90+)", systemImage: "square.grid.2x2")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(SubGuardTheme.indigo)

                    Button {
                        PreviewData.seedIfEmpty(into: modelContext)
                        HapticManager.notify(.success)
                    } label: {
                        Text("Ver ejemplos")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dashboardEmptyState")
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
