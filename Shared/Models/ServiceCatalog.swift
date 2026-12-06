import Foundation

struct CatalogService: Identifiable, Hashable {
    let key: String
    let name: String
    let category: ServiceCategory
    let colorHex: String
    let iconName: String
    let defaultPriceUSD: Double

    var id: String { key }
}

enum ServiceCatalog {
    static let all: [CatalogService] = [
        // Streaming de Video (12)
        CatalogService(key: "netflix", name: "Netflix", category: .streaming, colorHex: "#E50914", iconName: "play.rectangle.fill", defaultPriceUSD: 15.49),
        CatalogService(key: "prime_video", name: "Amazon Prime Video", category: .streaming, colorHex: "#00A8E1", iconName: "film.fill", defaultPriceUSD: 8.99),
        CatalogService(key: "max", name: "Max (HBO)", category: .streaming, colorHex: "#002BE7", iconName: "sparkles.tv.fill", defaultPriceUSD: 16.99),
        CatalogService(key: "disney_plus", name: "Disney+", category: .streaming, colorHex: "#113CCF", iconName: "star.circle.fill", defaultPriceUSD: 13.99),
        CatalogService(key: "apple_tv_plus", name: "Apple TV+", category: .streaming, colorHex: "#1D1D1F", iconName: "appletv.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "paramount_plus", name: "Paramount+", category: .streaming, colorHex: "#0064FF", iconName: "mountain.2.fill", defaultPriceUSD: 7.99),
        CatalogService(key: "crunchyroll", name: "Crunchyroll", category: .streaming, colorHex: "#F47521", iconName: "flame.fill", defaultPriceUSD: 7.99),
        CatalogService(key: "youtube_premium", name: "YouTube Premium", category: .streaming, colorHex: "#FF0000", iconName: "play.circle.fill", defaultPriceUSD: 13.99),
        CatalogService(key: "hulu", name: "Hulu", category: .streaming, colorHex: "#1CE783", iconName: "tv.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "star_plus", name: "Star+", category: .streaming, colorHex: "#C61D63", iconName: "star.fill", defaultPriceUSD: 10.99),
        CatalogService(key: "mubi", name: "MUBI", category: .streaming, colorHex: "#001489", iconName: "theatermasks.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "viki", name: "Viki", category: .streaming, colorHex: "#1C94E0", iconName: "captions.bubble.fill", defaultPriceUSD: 5.99),

        // Música y Audio (7)
        CatalogService(key: "spotify", name: "Spotify", category: .music, colorHex: "#1DB954", iconName: "waveform", defaultPriceUSD: 11.99),
        CatalogService(key: "apple_music", name: "Apple Music", category: .music, colorHex: "#FA243C", iconName: "music.note", defaultPriceUSD: 10.99),
        CatalogService(key: "tidal", name: "Tidal", category: .music, colorHex: "#18181B", iconName: "hifispeaker.fill", defaultPriceUSD: 10.99),
        CatalogService(key: "deezer", name: "Deezer", category: .music, colorHex: "#A238FF", iconName: "music.quarternote.3", defaultPriceUSD: 11.99),
        CatalogService(key: "audible", name: "Audible", category: .music, colorHex: "#F8991D", iconName: "book.closed.fill", defaultPriceUSD: 14.95),
        CatalogService(key: "youtube_music", name: "YouTube Music", category: .music, colorHex: "#FF0033", iconName: "headphones.circle.fill", defaultPriceUSD: 10.99),
        CatalogService(key: "soundcloud", name: "SoundCloud Go+", category: .music, colorHex: "#FF5500", iconName: "cloud.fill", defaultPriceUSD: 9.99),

        // Gaming (7)
        CatalogService(key: "ps_plus", name: "PlayStation Plus", category: .gaming, colorHex: "#003791", iconName: "playstation.logo", defaultPriceUSD: 9.99),
        CatalogService(key: "xbox_game_pass", name: "Xbox Game Pass", category: .gaming, colorHex: "#107C10", iconName: "xbox.logo", defaultPriceUSD: 19.99),
        CatalogService(key: "nintendo_online", name: "Nintendo Switch Online", category: .gaming, colorHex: "#E60012", iconName: "gamecontroller.fill", defaultPriceUSD: 3.99),
        CatalogService(key: "ea_play", name: "EA Play", category: .gaming, colorHex: "#FF4747", iconName: "trophy.fill", defaultPriceUSD: 5.99),
        CatalogService(key: "discord_nitro", name: "Discord Nitro", category: .gaming, colorHex: "#5865F2", iconName: "bubble.left.and.bubble.right.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "geforce_now", name: "GeForce NOW", category: .gaming, colorHex: "#76B900", iconName: "desktopcomputer", defaultPriceUSD: 9.99),
        CatalogService(key: "apple_arcade", name: "Apple Arcade", category: .gaming, colorHex: "#FF3B30", iconName: "arcade.stick", defaultPriceUSD: 6.99),

        // Productividad e IA (11)
        CatalogService(key: "chatgpt_plus", name: "ChatGPT Plus", category: .productivity, colorHex: "#10A37F", iconName: "brain.head.profile", defaultPriceUSD: 20.00),
        CatalogService(key: "claude_pro", name: "Claude Pro", category: .productivity, colorHex: "#D97757", iconName: "sparkles", defaultPriceUSD: 20.00),
        CatalogService(key: "gemini_advanced", name: "Gemini Advanced", category: .productivity, colorHex: "#4285F4", iconName: "wand.and.stars", defaultPriceUSD: 19.99),
        CatalogService(key: "icloud_plus", name: "iCloud+", category: .productivity, colorHex: "#3693F3", iconName: "icloud.fill", defaultPriceUSD: 2.99),
        CatalogService(key: "google_one", name: "Google One", category: .productivity, colorHex: "#34A853", iconName: "externaldrive.fill.badge.icloud", defaultPriceUSD: 2.99),
        CatalogService(key: "microsoft_365", name: "Microsoft 365", category: .productivity, colorHex: "#D83B01", iconName: "doc.text.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "adobe_cc", name: "Adobe Creative Cloud", category: .productivity, colorHex: "#DA1F26", iconName: "paintbrush.pointed.fill", defaultPriceUSD: 59.99),
        CatalogService(key: "notion", name: "Notion Plus", category: .productivity, colorHex: "#2F3437", iconName: "note.text", defaultPriceUSD: 10.00),
        CatalogService(key: "canva_pro", name: "Canva Pro", category: .productivity, colorHex: "#00C4CC", iconName: "square.on.circle.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "one_password", name: "1Password", category: .productivity, colorHex: "#0094F5", iconName: "key.fill", defaultPriceUSD: 2.99),
        CatalogService(key: "github_copilot", name: "GitHub Copilot", category: .productivity, colorHex: "#24292E", iconName: "chevron.left.forwardslash.chevron.right", defaultPriceUSD: 10.00),

        // Fitness y Salud (6)
        CatalogService(key: "apple_fitness", name: "Apple Fitness+", category: .fitness, colorHex: "#9BE518", iconName: "figure.run", defaultPriceUSD: 9.99),
        CatalogService(key: "strava", name: "Strava", category: .fitness, colorHex: "#FC4C02", iconName: "bicycle", defaultPriceUSD: 11.99),
        CatalogService(key: "duolingo_super", name: "Duolingo Super", category: .fitness, colorHex: "#58CC02", iconName: "graduationcap.fill", defaultPriceUSD: 6.99),
        CatalogService(key: "peloton", name: "Peloton", category: .fitness, colorHex: "#DF1C2F", iconName: "heart.fill", defaultPriceUSD: 12.99),
        CatalogService(key: "headspace", name: "Headspace", category: .fitness, colorHex: "#F47D31", iconName: "sun.max.fill", defaultPriceUSD: 12.99),
        CatalogService(key: "whoop", name: "WHOOP", category: .fitness, colorHex: "#1B1B1B", iconName: "waveform.path.ecg", defaultPriceUSD: 30.00),

        // Otros (4)
        CatalogService(key: "amazon_prime", name: "Amazon Prime", category: .other, colorHex: "#FF9900", iconName: "shippingbox.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "tinder", name: "Tinder Plus", category: .other, colorHex: "#FE3C72", iconName: "flame.circle.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "bumble", name: "Bumble Boost", category: .other, colorHex: "#FFC629", iconName: "bolt.heart.fill", defaultPriceUSD: 16.99),
        CatalogService(key: "nordvpn", name: "NordVPN", category: .other, colorHex: "#4687FF", iconName: "lock.shield.fill", defaultPriceUSD: 12.99),
    ]

    static let customIcons: [String] = [
        "creditcard.fill", "tv.fill", "film.fill", "music.note", "headphones",
        "gamecontroller.fill", "sparkles", "brain.head.profile", "icloud.fill",
        "figure.run", "heart.fill", "graduationcap.fill", "lock.shield.fill",
        "cart.fill", "newspaper.fill", "camera.fill", "envelope.fill", "bolt.fill"
    ]

    static func services(in category: ServiceCategory) -> [CatalogService] {
        all.filter { $0.category == category }
    }
}
