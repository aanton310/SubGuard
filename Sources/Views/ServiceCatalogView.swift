import SwiftUI

struct ServiceCatalogView: View {
    let defaultCurrencyCode: String
    let onSaved: (Subscription, NotificationScheduleOutcome) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filteredCategories: [(ServiceCategory, [CatalogService])] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return ServiceCategory.allCases.compactMap { category in
            let items = ServiceCatalog.services(in: category).filter {
                query.isEmpty
                    || $0.name.localizedCaseInsensitiveContains(query)
                    || category.displayName.localizedCaseInsensitiveContains(query)
            }
            return items.isEmpty ? nil : (category, items)
        }
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    AddEditSubscriptionView(
                        subscription: nil,
                        initialCatalogService: nil,
                        defaultCurrencyCode: defaultCurrencyCode,
                        onSaved: onSaved
                    )
                } label: {
                    HStack(spacing: 14) {
                        BrandBadge(iconName: "wand.and.stars", color: SubGuardTheme.indigo, size: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Crear suscripción personalizada")
                                .font(.headline.weight(.semibold))
                            Text("Nombre libre, ColorPicker, búsqueda de iconos y ciclo a medida")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .accessibilityIdentifier("customServiceButton")
            }

            ForEach(filteredCategories, id: \.0.id) { category, services in
                Section(category.displayName) {
                    ForEach(services) { service in
                        NavigationLink {
                            AddEditSubscriptionView(
                                subscription: nil,
                                initialCatalogService: service,
                                defaultCurrencyCode: defaultCurrencyCode,
                                onSaved: onSaved
                            )
                        } label: {
                            HStack(spacing: 12) {
                                BrandBadge(iconName: service.iconName, color: Color(hex: service.colorHex), size: 38)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(service.name)
                                        .font(.body.weight(.medium))
                                    Text(service.suggestedCycle.displayName)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(
                                    CurrencyConverter.format(
                                        CurrencyConverter.convert(service.defaultPriceUSD, from: "USD", to: defaultCurrencyCode),
                                        currencyCode: defaultCurrencyCode
                                    )
                                )
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                        .accessibilityIdentifier("catalogService_\(service.key)")
                    }
                }
            }
        }
        .navigationTitle("Catálogo (\(ServiceCatalog.all.count)+)")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Buscar plataforma...")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cerrar") {
                    dismiss()
                }
            }
        }
    }
}
