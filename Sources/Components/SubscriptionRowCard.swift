import SwiftUI

struct SubscriptionRowCard: View {
    let subscription: Subscription
    let primaryCurrencyCode: String
    var namespace: Namespace.ID?

    @Environment(\.colorScheme) private var colorScheme

    private var daysRemaining: Int {
        subscription.daysUntilRenewal()
    }

    private var urgencyColor: Color {
        if subscription.status != .active {
            return subscription.status.tintColor
        }
        if subscription.isFreeTrial && daysRemaining <= 3 {
            return .red
        }
        switch daysRemaining {
        case ...1: return .red
        case 2...4: return .orange
        default: return subscription.brandColor
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                badgeView

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(subscription.name)
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        if subscription.isFreeTrial {
                            Text("TRIAL")
                                .font(.system(size: 9, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    LinearGradient(
                                        colors: [.red, .orange],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    in: Capsule()
                                )
                                .fixedSize()
                        }
                    }

                    HStack(spacing: 5) {
                        Text(subscription.category.shortName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(subscription.billingCycle.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        if subscription.status == .active {
                            Text("·")
                                .foregroundStyle(.tertiary)
                            Text(subscription.reminderTimeFormatted)
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(subscription.formattedPrice)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(subscription.countdownLabel())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(urgencyColor)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(urgencyColor.opacity(0.14), in: Capsule())
                }
                .layoutPriority(1)
            }

            if subscription.status == .active {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(SubGuardTheme.secondarySurface(for: colorScheme))
                            .frame(height: 5)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [subscription.brandColor.opacity(0.8), urgencyColor],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, geo.size.width * subscription.cycleProgress()), height: 5)
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(14)
        .background(SubGuardTheme.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(SubGuardTheme.cardBorder(for: colorScheme), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var badgeView: some View {
        if let namespace {
            BrandBadge(iconName: subscription.iconName, color: subscription.brandColor, size: 46)
                .matchedGeometryEffect(id: "badge-\(subscription.id.uuidString)", in: namespace)
        } else {
            BrandBadge(iconName: subscription.iconName, color: subscription.brandColor, size: 46)
        }
    }
}
