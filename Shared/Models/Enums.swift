import Foundation
import SwiftUI

enum ServiceCategory: String, CaseIterable, Codable, Identifiable {
    case streaming
    case music
    case gaming
    case productivity
    case fitness
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .streaming: return "Streaming"
        case .music: return "Música y Audio"
        case .gaming: return "Gaming"
        case .productivity: return "Productividad e IA"
        case .fitness: return "Fitness y Salud"
        case .other: return "Otros"
        }
    }

    var shortName: String {
        switch self {
        case .streaming: return "Streaming"
        case .music: return "Música"
        case .gaming: return "Gaming"
        case .productivity: return "IA & Prod"
        case .fitness: return "Fitness"
        case .other: return "Otros"
        }
    }

    var iconName: String {
        switch self {
        case .streaming: return "play.tv.fill"
        case .music: return "headphones"
        case .gaming: return "gamecontroller.fill"
        case .productivity: return "sparkles"
        case .fitness: return "figure.run"
        case .other: return "square.grid.2x2.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .streaming: return Color(hex: "#E50914")
        case .music: return Color(hex: "#1DB954")
        case .gaming: return Color(hex: "#5865F2")
        case .productivity: return Color(hex: "#0EA5E9")
        case .fitness: return Color(hex: "#F97316")
        case .other: return Color(hex: "#8B5CF6")
        }
    }
}

enum BillingCycle: String, CaseIterable, Codable, Identifiable {
    case weekly
    case monthly
    case quarterly
    case semiannual
    case yearly
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .weekly: return "Semanal"
        case .monthly: return "Mensual"
        case .quarterly: return "Trimestral"
        case .semiannual: return "Semestral"
        case .yearly: return "Anual"
        case .custom: return "Personalizado"
        }
    }

    var shortLabel: String {
        switch self {
        case .weekly: return "/sem"
        case .monthly: return "/mes"
        case .quarterly: return "/trim"
        case .semiannual: return "/6m"
        case .yearly: return "/año"
        case .custom: return "/ciclo"
        }
    }

    func monthlyMultiplier(customDays: Int) -> Double {
        switch self {
        case .weekly: return 52.0 / 12.0
        case .monthly: return 1.0
        case .quarterly: return 1.0 / 3.0
        case .semiannual: return 1.0 / 6.0
        case .yearly: return 1.0 / 12.0
        case .custom:
            let safeDays = max(customDays, 1)
            return 30.4375 / Double(safeDays)
        }
    }

    func cycleDays(customDays: Int) -> Int {
        switch self {
        case .weekly: return 7
        case .monthly: return 30
        case .quarterly: return 90
        case .semiannual: return 182
        case .yearly: return 365
        case .custom: return max(customDays, 1)
        }
    }

    func nextDate(after date: Date, customDays: Int, calendar: Calendar = .current) -> Date {
        switch self {
        case .weekly:
            return calendar.date(byAdding: .day, value: 7, to: date) ?? date
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date) ?? date
        case .quarterly:
            return calendar.date(byAdding: .month, value: 3, to: date) ?? date
        case .semiannual:
            return calendar.date(byAdding: .month, value: 6, to: date) ?? date
        case .yearly:
            return calendar.date(byAdding: .year, value: 1, to: date) ?? date
        case .custom:
            return calendar.date(byAdding: .day, value: max(customDays, 1), to: date) ?? date
        }
    }
}

enum SubscriptionStatus: String, CaseIterable, Codable, Identifiable {
    case active
    case paused
    case cancelled
    case archived

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .active: return "Activa"
        case .paused: return "Pausada"
        case .cancelled: return "Cancelada"
        case .archived: return "Archivada"
        }
    }

    var iconName: String {
        switch self {
        case .active: return "checkmark.seal.fill"
        case .paused: return "pause.circle.fill"
        case .cancelled: return "xmark.octagon.fill"
        case .archived: return "archivebox.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .active: return .green
        case .paused: return .orange
        case .cancelled: return .red
        case .archived: return .secondary
        }
    }
}

enum ReminderLeadTime: Int, CaseIterable, Codable, Identifiable {
    case sameDay = 0
    case oneDay = 1
    case twoDays = 2
    case threeDays = 3
    case oneWeek = 7

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .sameDay: return "Mismo día"
        case .oneDay: return "1 día antes"
        case .twoDays: return "2 días antes"
        case .threeDays: return "3 días antes"
        case .oneWeek: return "1 semana antes"
        }
    }

    var shortName: String {
        switch self {
        case .sameDay: return "Hoy"
        case .oneDay: return "1d"
        case .twoDays: return "2d"
        case .threeDays: return "3d"
        case .oneWeek: return "7d"
        }
    }
}

enum CurrencyCode: String, CaseIterable, Codable, Identifiable {
    case usd = "USD"
    case eur = "EUR"
    case pen = "PEN"
    case mxn = "MXN"
    case gbp = "GBP"
    case cop = "COP"
    case ars = "ARS"
    case clp = "CLP"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .usd: return "$"
        case .eur: return "€"
        case .pen: return "S/"
        case .mxn: return "MX$"
        case .gbp: return "£"
        case .cop: return "COL$"
        case .ars: return "AR$"
        case .clp: return "CLP$"
        }
    }

    var displayName: String {
        switch self {
        case .usd: return "USD ($)"
        case .eur: return "EUR (€)"
        case .pen: return "PEN (S/)"
        case .mxn: return "MXN (MX$)"
        case .gbp: return "GBP (£)"
        case .cop: return "COP (COL$)"
        case .ars: return "ARS (AR$)"
        case .clp: return "CLP (CLP$)"
        }
    }

    /// Units of this currency per 1 USD (offline fallback for consistent multi-currency totals).
    var ratePerUSD: Double {
        switch self {
        case .usd: return 1.0
        case .eur: return 0.92
        case .pen: return 3.75
        case .mxn: return 19.8
        case .gbp: return 0.79
        case .cop: return 4350.0
        case .ars: return 1010.0
        case .clp: return 970.0
        }
    }
}

enum CurrencyConverter {
    static func convert(_ amount: Double, from sourceCode: String, to targetCode: String) -> Double {
        if sourceCode == targetCode { return amount }
        let source = CurrencyCode(rawValue: sourceCode) ?? .usd
        let target = CurrencyCode(rawValue: targetCode) ?? .usd
        let inUSD = amount / source.ratePerUSD
        return inUSD * target.ratePerUSD
    }

    static func format(_ amount: Double, currencyCode: String) -> String {
        let currency = CurrencyCode(rawValue: currencyCode) ?? .usd
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = (currency == .cop || currency == .clp) ? 0 : 2
        formatter.maximumFractionDigits = (currency == .cop || currency == .clp) ? 0 : 2
        let numberString = formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
        return "\(currency.symbol)\(numberString)"
    }
}
