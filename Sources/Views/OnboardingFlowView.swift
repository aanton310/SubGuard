import SwiftData
import SwiftUI

struct OnboardingFlowView: View {
    private enum Field: Hashable {
        case search
        case name
        case price
        case customMessage
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    let defaultCurrencyCode: String
    let onExploreWithSamples: () -> Void
    let onCompleted: (Subscription?, NotificationScheduleOutcome?) -> Void

    @FocusState private var focusedField: Field?
    @State private var step = 1
    @State private var searchText = ""
    @StateObject private var formVM: SubscriptionFormViewModel
    @State private var savedSubscription: Subscription?
    @State private var notificationOutcome: NotificationScheduleOutcome?
    @State private var isSaving = false

    private let popularKeys = ["netflix", "spotify", "prime_video", "max", "disney_plus", "icloud_plus", "chatgpt_plus"]
    private let quickMessageChips = [
        ("quickMsgChip_cancel", "Cancelar antes de que renueve"),
        ("quickMsgChip_review", "Revisar si la sigo usando"),
        ("quickMsgChip_card", "Usar tarjeta principal")
    ]

    init(
        defaultCurrencyCode: String,
        onExploreWithSamples: @escaping () -> Void,
        onCompleted: @escaping (Subscription?, NotificationScheduleOutcome?) -> Void
    ) {
        self.defaultCurrencyCode = defaultCurrencyCode
        self.onExploreWithSamples = onExploreWithSamples
        self.onCompleted = onCompleted
        _formVM = StateObject(wrappedValue: SubscriptionFormViewModel(defaultCurrencyCode: defaultCurrencyCode))
    }

    private var displayedServices: [CatalogService] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return popularKeys.compactMap { key in
                ServiceCatalog.all.first(where: { $0.key == key })
            }
        }
        return ServiceCatalog.all.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.category.displayName.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SubGuardTheme.pageBackground(for: colorScheme)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    headerBar
                    progressIndicator
                    Divider().opacity(0.4)

                    Group {
                        switch step {
                        case 1:
                            step1WelcomeAndServicePicker
                        case 2:
                            step2PriceAndCycle
                        case 3:
                            step3ReminderSetup
                        default:
                            step4CelebrationAndWidgetTip
                        }
                    }
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                }
            }
            .dismissKeyboardOnTapOutside {
                focusedField = nil
            }
            .toolbar(.hidden, for: .navigationBar)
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
            }
        }
    }

    private var headerBar: some View {
        HStack {
            if step == 2 || step == 3 {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                        step -= 1
                    }
                } label: {
                    Label("Atrás", systemImage: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                }
                .accessibilityIdentifier("onboardingBackButton")
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(SubGuardTheme.accent)
                    Text("SubGuard")
                        .font(.headline.weight(.bold))
                }
            }

            Spacer()

            if step < 4 {
                Button("Explorar con ejemplos") {
                    HapticManager.impact(.light)
                    onExploreWithSamples()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("onboardingExploreSampleButton")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    private var progressIndicator: some View {
        HStack(spacing: 6) {
            ForEach(1...4, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? SubGuardTheme.accent : SubGuardTheme.secondarySurface(for: colorScheme))
                    .frame(height: 5)
                    .animation(.spring(response: 0.35), value: step)
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    private var step1WelcomeAndServicePicker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("TUYA PARA SIEMPRE · PAGO ÚNICO")
                        .font(.caption2.weight(.heavy))
                        .tracking(0.8)
                        .foregroundStyle(SubGuardTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(SubGuardTheme.accent.opacity(0.14), in: Capsule())

                    Text("Registra tu primera suscripción en 15 segundos")
                        .font(.system(.title, design: .rounded).weight(.bold))

                    Text("Sin cuentas, sin suscripciones ocultas ni anuncios. Elige una plataforma o crea una personalizada.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Buscar entre \(ServiceCatalog.all.count)+ plataformas...", text: $searchText)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .search)
                        .submitLabel(.search)
                        .accessibilityIdentifier("onboardingSearchField")
                }
                .padding(12)
                .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(displayedServices) { service in
                        Button {
                            formVM.applyCatalogService(service)
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                step = 2
                            }
                        } label: {
                            HStack(spacing: 10) {
                                BrandBadge(iconName: service.iconName, color: Color(hex: service.colorHex), size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(service.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text(
                                        CurrencyConverter.format(
                                            CurrencyConverter.convert(service.defaultPriceUSD, from: "USD", to: formVM.currencyCode),
                                            currencyCode: formVM.currencyCode
                                        )
                                    )
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("onboardingService_\(service.key)")
                    }

                    Button {
                        formVM.name = ""
                        formVM.priceText = "9.99"
                        formVM.brandColor = SubGuardTheme.indigo
                        formVM.iconName = "sparkles"
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                            step = 2
                        }
                    } label: {
                        HStack(spacing: 10) {
                            BrandBadge(iconName: "wand.and.stars", color: SubGuardTheme.indigo, size: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Personalizada")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("Cualquier servicio")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(SubGuardTheme.indigo.opacity(0.45), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboardingCustomServiceButton")
                }
            }
            .padding(18)
        }
    }

    private var step2PriceAndCycle: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    BrandBadge(iconName: formVM.iconName, color: formVM.brandColor, size: 58)
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Nombre del servicio", text: $formVM.name)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .focused($focusedField, equals: .name)
                            .submitLabel(.done)
                            .accessibilityIdentifier("onboardingNameField")
                        Text("Paso 2 · Precio y frecuencia")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(16)
                .background(
                    LinearGradient(
                        colors: [formVM.brandColor.opacity(0.22), SubGuardTheme.cardBackground(for: colorScheme)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(formVM.brandColor.opacity(0.4), lineWidth: 1))

                VStack(alignment: .leading, spacing: 12) {
                    Text("¿Cuánto pagas?")
                        .font(.headline.weight(.bold))

                    HStack(spacing: 10) {
                        TextField("0.00", text: $formVM.priceText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .focused($focusedField, equals: .price)
                            .accessibilityIdentifier("onboardingPriceField")

                        Picker("Moneda", selection: $formVM.currencyCode) {
                            ForEach(CurrencyCode.allCases) { currency in
                                Text(currency.displayName).tag(currency.rawValue)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    .padding(14)
                    .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))

                    Text("Ciclo de cobro")
                        .font(.subheadline.weight(.semibold))
                        .padding(.top, 4)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 102), spacing: 8)], spacing: 8) {
                        ForEach(BillingCycle.allCases) { cycle in
                            let selected = formVM.billingCycle == cycle
                            Button {
                                formVM.billingCycle = cycle
                                HapticManager.selection()
                            } label: {
                                Text(cycle.displayName)
                                    .font(.caption.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        selected ? formVM.brandColor : SubGuardTheme.cardBackground(for: colorScheme),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                    .foregroundStyle(selected ? .white : .primary)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(selected ? Color.clear : SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if formVM.billingCycle == .custom {
                        Stepper("Cada \(formVM.customIntervalDays) días", value: $formVM.customIntervalDays, in: 1...365)
                            .padding(.top, 4)
                    }

                    Toggle(isOn: $formVM.isFreeTrial) {
                        Label("Es una Prueba Gratuita (Free Trial)", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .tint(.orange)
                    .padding(12)
                    .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityIdentifier("onboardingFreeTrialToggle")

                    HStack {
                        Text("Equivalente anual en vivo:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(CurrencyConverter.format(formVM.estimatedYearlyInSelectedCurrency, currencyCode: formVM.currencyCode))
                            .font(.headline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(SubGuardTheme.accent)
                            .accessibilityIdentifier("onboardingLiveYearlyEstimate")
                    }
                    .padding(14)
                    .background(SubGuardTheme.secondarySurface(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Button {
                    focusedField = nil
                    UIApplication.dismissKeyboard()
                    HapticManager.impact(.light)
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                        step = 3
                    }
                } label: {
                    Text("Siguiente · Configurar alerta")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(formVM.isValid ? SubGuardTheme.indigo : Color.gray.opacity(0.4), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .disabled(!formVM.isValid)
                .accessibilityIdentifier("onboardingNextStep2Button")
            }
            .padding(18)
        }
    }

    private var step3ReminderSetup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("¿Cuándo te avisamos?")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                    Text("Elige la fecha de tu próximo cobro, la hora exacta y una nota rápida.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 12) {
                    DatePicker("Próximo cobro", selection: $formVM.nextBillingDate, displayedComponents: .date)
                    Divider()
                    DatePicker("Hora exacta de alerta", selection: $formVM.reminderTime, displayedComponents: .hourAndMinute)
                        .accessibilityIdentifier("onboardingReminderTimePicker")
                }
                .padding(16)
                .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Antelación")
                        .font(.subheadline.weight(.semibold))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 8)], spacing: 8) {
                        ForEach(ReminderLeadTime.allCases) { lead in
                            let selected = formVM.selectedLeadTimes.contains(lead)
                            Button {
                                formVM.toggleLeadTime(lead)
                            } label: {
                                Text(lead.displayName)
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(
                                        selected ? SubGuardTheme.indigo : SubGuardTheme.cardBackground(for: colorScheme),
                                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    )
                                    .foregroundStyle(selected ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("onboardingLeadTime_\(lead.rawValue)")
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Mensaje personalizado")
                        .font(.subheadline.weight(.semibold))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickMessageChips, id: \.0) { chipId, messageText in
                                Button(messageText) {
                                    formVM.customReminderMessage = messageText
                                    HapticManager.selection()
                                }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(SubGuardTheme.secondarySurface(for: colorScheme), in: Capsule())
                                .foregroundStyle(.primary)
                                .accessibilityIdentifier(chipId)
                            }
                        }
                    }

                    TextField("Ej. Cancelar antes de las 6 PM", text: $formVM.customReminderMessage, axis: .vertical)
                        .lineLimit(2...4)
                        .focused($focusedField, equals: .customMessage)
                        .padding(12)
                        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))
                        .accessibilityIdentifier("onboardingCustomMsgField")
                }

                Button {
                    focusedField = nil
                    UIApplication.dismissKeyboard()
                    guard !isSaving else { return }
                    isSaving = true
                    Task {
                        let (sub, outcome) = await formVM.save(into: modelContext)
                        savedSubscription = sub
                        notificationOutcome = outcome
                        isSaving = false
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            step = 4
                        }
                    }
                } label: {
                    HStack {
                        if isSaving {
                            ProgressView().tint(.white)
                        }
                        Text("Guardar y Activar Alerta")
                            .font(.headline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(SubGuardTheme.indigo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(.white)
                }
                .accessibilityIdentifier("onboardingSaveActivateButton")
            }
            .padding(18)
        }
    }

    private var step4CelebrationAndWidgetTip: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.16))
                            .frame(width: 84, height: 84)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.green)
                    }

                    Text("¡Alerta Activada!")
                        .font(.system(.title, design: .rounded).weight(.bold))

                    if let savedSubscription {
                        let formatter: DateFormatter = {
                            let f = DateFormatter()
                            f.locale = Locale(identifier: "es_ES")
                            f.dateFormat = "d 'de' MMMM"
                            return f
                        }()
                        Text("Listo, te avisaremos el \(formatter.string(from: savedSubscription.effectiveRenewalDate())) a las \(savedSubscription.reminderTimeFormatted).")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    if notificationOutcome == .permissionDenied,
                       let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                        Button {
                            UIApplication.shared.open(settingsURL)
                        } label: {
                            Label("Activar notificaciones en Ajustes", systemImage: "bell.badge.fill")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.orange.opacity(0.18), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(22)
                .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "rectangle.grid.2x2.fill")
                            .foregroundStyle(SubGuardTheme.accent)
                        Text("Tip Pro: Añade el Widget a tu inicio")
                            .font(.headline.weight(.bold))
                    }

                    Text("Consulta tu gasto mensual y próximas renovaciones sin abrir la app:")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    widgetTipRow(number: "1", text: "Mantén pulsado un espacio vacío en tu pantalla de inicio.")
                    widgetTipRow(number: "2", text: "Toca Editar (+) arriba a la izquierda y busca \"SubGuard\".")
                    widgetTipRow(number: "3", text: "Elige tamaño Pequeño, Mediano, Grande o Pantalla de Bloqueo.")
                }
                .padding(18)
                .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1))

                Button {
                    HapticManager.impact(.medium)
                    onCompleted(savedSubscription, notificationOutcome)
                } label: {
                    Text("Ir a mi Dashboard")
                        .font(.headline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(SubGuardTheme.indigo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .accessibilityIdentifier("onboardingFinishButton")
            }
            .padding(18)
        }
    }

    private func widgetTipRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(SubGuardTheme.indigo, in: Circle())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }
}
