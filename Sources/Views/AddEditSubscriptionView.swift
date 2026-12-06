import SwiftUI

struct AddEditSubscriptionView: View {
    private enum Field: Hashable {
        case name
        case iconSearch
        case price
        case reminderMessage
        case notes
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @StateObject private var viewModel: SubscriptionFormViewModel
    @FocusState private var focusedField: Field?
    @State private var iconSearchText = ""
    @State private var isSaving = false
    let onSaved: (Subscription, NotificationScheduleOutcome) -> Void

    private var filteredIcons: [String] {
        let q = iconSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return ServiceCatalog.customIcons }
        return ServiceCatalog.customIcons.filter { $0.localizedCaseInsensitiveContains(q) }
    }

    init(
        subscription: Subscription? = nil,
        initialCatalogService: CatalogService? = nil,
        defaultCurrencyCode: String = "USD",
        onSaved: @escaping (Subscription, NotificationScheduleOutcome) -> Void
    ) {
        let vm = SubscriptionFormViewModel(
            subscription: subscription,
            defaultCurrencyCode: defaultCurrencyCode
        )
        if let initialCatalogService {
            vm.applyCatalogService(initialCatalogService)
        }
        _viewModel = StateObject(wrappedValue: vm)
        self.onSaved = onSaved
    }

    var body: some View {
        Form {
            Section("Servicio") {
                HStack(spacing: 14) {
                    BrandBadge(iconName: viewModel.iconName, color: viewModel.brandColor, size: 50)
                    TextField("Nombre (ej. Netflix, Gimnasio...)", text: $viewModel.name)
                        .font(.headline)
                        .focused($focusedField, equals: .name)
                        .submitLabel(.done)
                        .accessibilityIdentifier("subscriptionNameField")
                }

                Picker("Categoría", selection: $viewModel.category) {
                    ForEach(ServiceCategory.allCases) { category in
                        Label(category.displayName, systemImage: category.iconName)
                            .tag(category)
                    }
                }

                ColorPicker("Color de marca", selection: $viewModel.brandColor, supportsOpacity: false)

                VStack(alignment: .leading, spacing: 8) {
                    TextField("Filtrar iconos (ej. film, heart, cloud...)", text: $iconSearchText)
                        .font(.caption)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .iconSearch)
                        .submitLabel(.done)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(filteredIcons, id: \.self) { icon in
                                Button {
                                    viewModel.iconName = icon
                                    HapticManager.selection()
                                } label: {
                                    Image(systemName: icon)
                                        .font(.body.weight(.semibold))
                                        .frame(width: 36, height: 36)
                                        .background(
                                            viewModel.iconName == icon
                                                ? viewModel.brandColor
                                                : SubGuardTheme.secondarySurface(for: colorScheme),
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        )
                                        .foregroundStyle(viewModel.iconName == icon ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            Section("Facturación") {
                HStack {
                    TextField("0.00", text: $viewModel.priceText)
                        .keyboardType(.decimalPad)
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .focused($focusedField, equals: .price)
                        .accessibilityIdentifier("subscriptionPriceField")

                    Picker("Moneda", selection: $viewModel.currencyCode) {
                        ForEach(CurrencyCode.allCases) { currency in
                            Text(currency.displayName).tag(currency.rawValue)
                        }
                    }
                    .labelsHidden()
                }

                Picker("Ciclo de cobro", selection: $viewModel.billingCycle) {
                    ForEach(BillingCycle.allCases) { cycle in
                        Text(cycle.displayName).tag(cycle)
                    }
                }

                if viewModel.billingCycle == .custom {
                    Stepper("Cada \(viewModel.customIntervalDays) días", value: $viewModel.customIntervalDays, in: 1...365)
                }

                DatePicker(
                    "Próxima renovación",
                    selection: $viewModel.nextBillingDate,
                    displayedComponents: .date
                )

                Toggle(isOn: $viewModel.isFreeTrial) {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Prueba Gratuita (Free Trial)")
                            Text("Muestra insignia destacada antes del cobro")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityIdentifier("freeTrialToggle")
            }

            Section("Recordatorios Granulares") {
                DatePicker(
                    "Hora exacta de alerta",
                    selection: $viewModel.reminderTime,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityIdentifier("reminderTimePicker")

                VStack(alignment: .leading, spacing: 8) {
                    Text("Antelación (puedes elegir varias)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 8)], spacing: 8) {
                        ForEach(ReminderLeadTime.allCases) { lead in
                            let selected = viewModel.selectedLeadTimes.contains(lead)
                            Button {
                                viewModel.toggleLeadTime(lead)
                            } label: {
                                Text(lead.displayName)
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(
                                        selected
                                            ? SubGuardTheme.indigo
                                            : SubGuardTheme.secondarySurface(for: colorScheme),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .foregroundStyle(selected ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("leadTimeChip_\(lead.rawValue)")
                        }
                    }
                }
                .padding(.vertical, 4)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Mensaje personalizado de alerta")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField(
                        "Ej. Cancelar antes de las 6 PM si no terminé la serie",
                        text: $viewModel.customReminderMessage,
                        axis: .vertical
                    )
                    .lineLimit(2...4)
                    .focused($focusedField, equals: .reminderMessage)
                    .accessibilityIdentifier("customReminderMessageField")

                    Text("Vista previa: \(viewModel.smartPreviewMessage)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
            }

            Section("Notas") {
                TextField("Tarjeta asociada, plan familiar, etc.", text: $viewModel.notes, axis: .vertical)
                    .lineLimit(2...4)
                    .focused($focusedField, equals: .notes)
            }
        }
        .dismissKeyboardOnTapOutside {
            focusedField = nil
        }
        .navigationTitle(viewModel.isEditing ? "Editar Suscripción" : "Nueva Suscripción")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Listo") {
                    focusedField = nil
                    UIApplication.dismissKeyboard()
                }
                .fontWeight(.bold)
                .foregroundStyle(SubGuardTheme.accent)
                .accessibilityIdentifier("keyboardDoneButton")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Guardar") {
                    focusedField = nil
                    UIApplication.dismissKeyboard()
                    guard !isSaving else { return }
                    isSaving = true
                    Task {
                        let (sub, outcome) = await viewModel.save(into: modelContext)
                        isSaving = false
                        onSaved(sub, outcome)
                        dismiss()
                    }
                }
                .fontWeight(.bold)
                .disabled(!viewModel.isValid || isSaving)
                .accessibilityIdentifier("saveSubscriptionButton")
            }
        }
    }
}
