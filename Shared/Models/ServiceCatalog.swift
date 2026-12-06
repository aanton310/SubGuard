import Foundation

struct CatalogService: Identifiable, Hashable {
    let key: String
    let name: String
    let category: ServiceCategory
    let colorHex: String
    let iconName: String
    let defaultPriceUSD: Double
    let suggestedCycle: BillingCycle

    var id: String { key }

    init(
        key: String,
        name: String,
        category: ServiceCategory,
        colorHex: String,
        iconName: String,
        defaultPriceUSD: Double,
        suggestedCycle: BillingCycle = .monthly
    ) {
        self.key = key
        self.name = name
        self.category = category
        self.colorHex = colorHex
        self.iconName = iconName
        self.defaultPriceUSD = defaultPriceUSD
        self.suggestedCycle = suggestedCycle
    }
}

enum ServiceCatalog {
    static let all: [CatalogService] = [
        // 1. Streaming de Video y TV (25)
        CatalogService(key: "netflix", name: "Netflix", category: .streaming, colorHex: "#E50914", iconName: "play.rectangle.fill", defaultPriceUSD: 15.49),
        CatalogService(key: "prime_video", name: "Amazon Prime Video", category: .streaming, colorHex: "#00A8E1", iconName: "film.fill", defaultPriceUSD: 8.99),
        CatalogService(key: "max", name: "Max (HBO)", category: .streaming, colorHex: "#002BE7", iconName: "sparkles.tv.fill", defaultPriceUSD: 16.99),
        CatalogService(key: "disney_plus", name: "Disney+", category: .streaming, colorHex: "#113CCF", iconName: "star.circle.fill", defaultPriceUSD: 13.99),
        CatalogService(key: "apple_tv_plus", name: "Apple TV+", category: .streaming, colorHex: "#1D1D1F", iconName: "appletv.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "paramount_plus", name: "Paramount+", category: .streaming, colorHex: "#0064FF", iconName: "mountain.2.fill", defaultPriceUSD: 7.99),
        CatalogService(key: "crunchyroll", name: "Crunchyroll", category: .streaming, colorHex: "#F47521", iconName: "flame.fill", defaultPriceUSD: 7.99),
        CatalogService(key: "youtube_premium", name: "YouTube Premium", category: .streaming, colorHex: "#FF0000", iconName: "play.circle.fill", defaultPriceUSD: 13.99),
        CatalogService(key: "hulu", name: "Hulu", category: .streaming, colorHex: "#1CE783", iconName: "tv.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "peacock", name: "Peacock", category: .streaming, colorHex: "#000000", iconName: "bird.fill", defaultPriceUSD: 7.99),
        CatalogService(key: "star_plus", name: "Star+", category: .streaming, colorHex: "#C61D63", iconName: "star.fill", defaultPriceUSD: 10.99),
        CatalogService(key: "mubi", name: "MUBI", category: .streaming, colorHex: "#001489", iconName: "theatermasks.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "viki", name: "Viki", category: .streaming, colorHex: "#1C94E0", iconName: "captions.bubble.fill", defaultPriceUSD: 5.99),
        CatalogService(key: "vix_premium", name: "ViX Premium", category: .streaming, colorHex: "#FF5A00", iconName: "play.tv.fill", defaultPriceUSD: 6.99),
        CatalogService(key: "mercado_play", name: "Mercado Play / Meli+", category: .streaming, colorHex: "#FFE600", iconName: "play.square.fill", defaultPriceUSD: 5.99),
        CatalogService(key: "directv_go", name: "DirecTV GO (DGO)", category: .streaming, colorHex: "#0072CE", iconName: "antenna.radiowaves.left.and.right", defaultPriceUSD: 14.99),
        CatalogService(key: "movistar_tv", name: "Movistar Play / TV", category: .streaming, colorHex: "#019DF4", iconName: "tv.and.mediabox", defaultPriceUSD: 12.99),
        CatalogService(key: "claro_video", name: "Claro Video", category: .streaming, colorHex: "#DA291C", iconName: "video.fill", defaultPriceUSD: 6.99),
        CatalogService(key: "plex_pass", name: "Plex Pass", category: .streaming, colorHex: "#E5A00D", iconName: "server.rack", defaultPriceUSD: 4.99),
        CatalogService(key: "pluto_tv", name: "Pluto TV+", category: .streaming, colorHex: "#FFF200", iconName: "tv.circle.fill", defaultPriceUSD: 4.99),
        CatalogService(key: "twitch_turbo", name: "Twitch Turbo", category: .streaming, colorHex: "#9146FF", iconName: "video.badge.waveform.fill", defaultPriceUSD: 11.99),
        CatalogService(key: "f1_tv_pro", name: "F1 TV Pro", category: .streaming, colorHex: "#E10600", iconName: "flag.checkered", defaultPriceUSD: 10.99),
        CatalogService(key: "nba_league_pass", name: "NBA League Pass", category: .streaming, colorHex: "#1D428A", iconName: "basketball.fill", defaultPriceUSD: 16.99),
        CatalogService(key: "dazn", name: "DAZN", category: .streaming, colorHex: "#0C161C", iconName: "sportscourt.fill", defaultPriceUSD: 19.99),
        CatalogService(key: "espn_plus", name: "ESPN+", category: .streaming, colorHex: "#D50A0A", iconName: "figure.soccer", defaultPriceUSD: 11.99),

        // 2. Música, Podcasts y Audiolibros (11)
        CatalogService(key: "spotify", name: "Spotify", category: .music, colorHex: "#1DB954", iconName: "waveform", defaultPriceUSD: 11.99),
        CatalogService(key: "apple_music", name: "Apple Music", category: .music, colorHex: "#FA243C", iconName: "music.note", defaultPriceUSD: 10.99),
        CatalogService(key: "youtube_music", name: "YouTube Music", category: .music, colorHex: "#FF0033", iconName: "headphones.circle.fill", defaultPriceUSD: 10.99),
        CatalogService(key: "tidal", name: "Tidal", category: .music, colorHex: "#18181B", iconName: "hifispeaker.fill", defaultPriceUSD: 10.99),
        CatalogService(key: "deezer", name: "Deezer", category: .music, colorHex: "#A238FF", iconName: "music.quarternote.3", defaultPriceUSD: 11.99),
        CatalogService(key: "amazon_music", name: "Amazon Music Unlimited", category: .music, colorHex: "#00A8E1", iconName: "music.note.list", defaultPriceUSD: 10.99),
        CatalogService(key: "soundcloud", name: "SoundCloud Go+", category: .music, colorHex: "#FF5500", iconName: "cloud.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "audible", name: "Audible", category: .music, colorHex: "#F8991D", iconName: "book.closed.fill", defaultPriceUSD: 14.95),
        CatalogService(key: "storytel", name: "Storytel", category: .music, colorHex: "#FF4F1F", iconName: "books.vertical.fill", defaultPriceUSD: 11.99),
        CatalogService(key: "podimo", name: "Podimo", category: .music, colorHex: "#6D28D9", iconName: "mic.fill", defaultPriceUSD: 4.99),
        CatalogService(key: "pocket_casts", name: "Pocket Casts Plus", category: .music, colorHex: "#F43E37", iconName: "antenna.radiowaves.left.and.right.circle.fill", defaultPriceUSD: 3.99),

        // 3. Videojuegos y Suscripciones Gamer (11)
        CatalogService(key: "ps_plus", name: "PlayStation Plus", category: .gaming, colorHex: "#003791", iconName: "playstation.logo", defaultPriceUSD: 9.99),
        CatalogService(key: "xbox_game_pass", name: "Xbox Game Pass", category: .gaming, colorHex: "#107C10", iconName: "xbox.logo", defaultPriceUSD: 19.99),
        CatalogService(key: "nintendo_online", name: "Nintendo Switch Online", category: .gaming, colorHex: "#E60012", iconName: "gamecontroller.fill", defaultPriceUSD: 3.99),
        CatalogService(key: "ea_play", name: "EA Play", category: .gaming, colorHex: "#FF4747", iconName: "trophy.fill", defaultPriceUSD: 5.99),
        CatalogService(key: "ubisoft_plus", name: "Ubisoft+", category: .gaming, colorHex: "#0070FF", iconName: "shield.lefthalf.filled", defaultPriceUSD: 17.99),
        CatalogService(key: "discord_nitro", name: "Discord Nitro", category: .gaming, colorHex: "#5865F2", iconName: "bubble.left.and.bubble.right.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "geforce_now", name: "GeForce NOW", category: .gaming, colorHex: "#76B900", iconName: "desktopcomputer", defaultPriceUSD: 9.99),
        CatalogService(key: "apple_arcade", name: "Apple Arcade", category: .gaming, colorHex: "#FF3B30", iconName: "arcade.stick", defaultPriceUSD: 6.99),
        CatalogService(key: "humble_choice", name: "Humble Choice", category: .gaming, colorHex: "#CC2929", iconName: "giftcard.fill", defaultPriceUSD: 11.99),
        CatalogService(key: "wow", name: "World of Warcraft", category: .gaming, colorHex: "#0074E0", iconName: "wand.and.stars.inverse", defaultPriceUSD: 14.99),
        CatalogService(key: "ffxiv", name: "Final Fantasy XIV", category: .gaming, colorHex: "#7C3AED", iconName: "sparkles", defaultPriceUSD: 12.99),

        // 4. Inteligencia Artificial y Desarrollo (11)
        CatalogService(key: "chatgpt_plus", name: "ChatGPT Plus", category: .ai, colorHex: "#10A37F", iconName: "brain.head.profile", defaultPriceUSD: 20.00),
        CatalogService(key: "claude_pro", name: "Claude Pro", category: .ai, colorHex: "#D97757", iconName: "sparkles", defaultPriceUSD: 20.00),
        CatalogService(key: "gemini_advanced", name: "Gemini Advanced", category: .ai, colorHex: "#4285F4", iconName: "wand.and.stars", defaultPriceUSD: 19.99),
        CatalogService(key: "perplexity_pro", name: "Perplexity Pro", category: .ai, colorHex: "#20808D", iconName: "magnifyingglass.circle.fill", defaultPriceUSD: 20.00),
        CatalogService(key: "midjourney", name: "Midjourney", category: .ai, colorHex: "#1E293B", iconName: "photo.artframe", defaultPriceUSD: 10.00),
        CatalogService(key: "github_copilot", name: "GitHub Copilot", category: .ai, colorHex: "#24292E", iconName: "chevron.left.forwardslash.chevron.right", defaultPriceUSD: 10.00),
        CatalogService(key: "cursor_pro", name: "Cursor Pro", category: .ai, colorHex: "#0F172A", iconName: "terminal.fill", defaultPriceUSD: 20.00),
        CatalogService(key: "poe", name: "Poe", category: .ai, colorHex: "#5B4BFF", iconName: "message.badge.waveform.fill", defaultPriceUSD: 19.99),
        CatalogService(key: "suno_ai", name: "Suno AI", category: .ai, colorHex: "#F59E0B", iconName: "music.mic", defaultPriceUSD: 10.00),
        CatalogService(key: "elevenlabs", name: "ElevenLabs", category: .ai, colorHex: "#18181B", iconName: "waveform.and.mic", defaultPriceUSD: 5.00),
        CatalogService(key: "runway_ml", name: "Runway ML", category: .ai, colorHex: "#111827", iconName: "film.stack.fill", defaultPriceUSD: 15.00),

        // 5. Nube, Productividad y Software (17)
        CatalogService(key: "icloud_plus", name: "iCloud+", category: .productivity, colorHex: "#3693F3", iconName: "icloud.fill", defaultPriceUSD: 2.99),
        CatalogService(key: "google_one", name: "Google One", category: .productivity, colorHex: "#34A853", iconName: "externaldrive.fill.badge.icloud", defaultPriceUSD: 2.99),
        CatalogService(key: "microsoft_365", name: "Microsoft 365", category: .productivity, colorHex: "#D83B01", iconName: "doc.text.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "dropbox", name: "Dropbox Plus", category: .productivity, colorHex: "#0061FF", iconName: "archivebox.fill", defaultPriceUSD: 11.99),
        CatalogService(key: "onedrive", name: "OneDrive", category: .productivity, colorHex: "#0078D4", iconName: "cloud.fill", defaultPriceUSD: 1.99),
        CatalogService(key: "adobe_cc", name: "Adobe Creative Cloud", category: .productivity, colorHex: "#DA1F26", iconName: "paintbrush.pointed.fill", defaultPriceUSD: 59.99),
        CatalogService(key: "canva_pro", name: "Canva Pro", category: .productivity, colorHex: "#00C4CC", iconName: "square.on.circle.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "notion", name: "Notion Plus", category: .productivity, colorHex: "#2F3437", iconName: "note.text", defaultPriceUSD: 10.00),
        CatalogService(key: "evernote", name: "Evernote", category: .productivity, colorHex: "#00A82D", iconName: "book.pages.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "todoist", name: "Todoist Pro", category: .productivity, colorHex: "#E44332", iconName: "checklist", defaultPriceUSD: 5.00),
        CatalogService(key: "one_password", name: "1Password", category: .productivity, colorHex: "#0094F5", iconName: "key.fill", defaultPriceUSD: 2.99),
        CatalogService(key: "bitwarden", name: "Bitwarden Premium", category: .productivity, colorHex: "#175DDC", iconName: "lock.shield.fill", defaultPriceUSD: 10.00, suggestedCycle: .yearly),
        CatalogService(key: "proton_vpn", name: "ProtonVPN", category: .productivity, colorHex: "#6D4AFF", iconName: "network.badge.shield.half.filled", defaultPriceUSD: 9.99),
        CatalogService(key: "nordvpn", name: "NordVPN", category: .productivity, colorHex: "#4687FF", iconName: "lock.shield.fill", defaultPriceUSD: 12.99),
        CatalogService(key: "expressvpn", name: "ExpressVPN", category: .productivity, colorHex: "#DA3940", iconName: "shield.checkered", defaultPriceUSD: 12.95),
        CatalogService(key: "surfshark", name: "Surfshark", category: .productivity, colorHex: "#178A9C", iconName: "checkmark.shield.fill", defaultPriceUSD: 15.45),
        CatalogService(key: "capcut_pro", name: "CapCut Pro", category: .productivity, colorHex: "#111111", iconName: "scissors", defaultPriceUSD: 9.99),

        // 6. Fitness, Salud y Bienestar (9)
        CatalogService(key: "apple_fitness", name: "Apple Fitness+", category: .fitness, colorHex: "#9BE518", iconName: "figure.run", defaultPriceUSD: 9.99),
        CatalogService(key: "strava", name: "Strava", category: .fitness, colorHex: "#FC4C02", iconName: "bicycle", defaultPriceUSD: 11.99),
        CatalogService(key: "duolingo_super", name: "Duolingo Super", category: .fitness, colorHex: "#58CC02", iconName: "graduationcap.fill", defaultPriceUSD: 6.99),
        CatalogService(key: "calm", name: "Calm", category: .fitness, colorHex: "#2F80ED", iconName: "moon.stars.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "headspace", name: "Headspace", category: .fitness, colorHex: "#F47D31", iconName: "sun.max.fill", defaultPriceUSD: 12.99),
        CatalogService(key: "myfitnesspal", name: "MyFitnessPal", category: .fitness, colorHex: "#0066EE", iconName: "fork.knife", defaultPriceUSD: 19.99),
        CatalogService(key: "peloton", name: "Peloton", category: .fitness, colorHex: "#DF1C2F", iconName: "heart.fill", defaultPriceUSD: 12.99),
        CatalogService(key: "smart_fit", name: "Smart Fit / Gimnasio", category: .fitness, colorHex: "#FFB800", iconName: "dumbbell.fill", defaultPriceUSD: 29.99),
        CatalogService(key: "whoop", name: "WHOOP", category: .fitness, colorHex: "#1B1B1B", iconName: "waveform.path.ecg", defaultPriceUSD: 30.00),

        // 7. Compras, Delivery y Estilo de Vida (10)
        CatalogService(key: "amazon_prime", name: "Amazon Prime", category: .shopping, colorHex: "#FF9900", iconName: "shippingbox.fill", defaultPriceUSD: 14.99),
        CatalogService(key: "rappi_pro", name: "Rappi Pro", category: .shopping, colorHex: "#FF441F", iconName: "takeoutbag.and.cup.and.straw.fill", defaultPriceUSD: 6.99),
        CatalogService(key: "uber_one", name: "Uber One", category: .shopping, colorHex: "#000000", iconName: "car.fill", defaultPriceUSD: 9.99),
        CatalogService(key: "pedidosya_plus", name: "PedidosYa Plus", category: .shopping, colorHex: "#FA0050", iconName: "bag.fill", defaultPriceUSD: 4.99),
        CatalogService(key: "mercado_libre", name: "Mercado Libre (Meli+)", category: .shopping, colorHex: "#FFE600", iconName: "cart.fill", defaultPriceUSD: 5.99),
        CatalogService(key: "tinder", name: "Tinder Gold / Platinum", category: .shopping, colorHex: "#FE3C72", iconName: "flame.circle.fill", defaultPriceUSD: 24.99),
        CatalogService(key: "bumble", name: "Bumble Boost / Premium", category: .shopping, colorHex: "#FFC629", iconName: "bolt.heart.fill", defaultPriceUSD: 19.99),
        CatalogService(key: "kindle_unlimited", name: "Kindle Unlimited", category: .shopping, colorHex: "#007EB9", iconName: "book.fill", defaultPriceUSD: 11.99),
        CatalogService(key: "scribd", name: "Scribd / Everand", category: .shopping, colorHex: "#1E7B85", iconName: "books.vertical.fill", defaultPriceUSD: 11.99),
        CatalogService(key: "nyt", name: "The New York Times", category: .shopping, colorHex: "#121212", iconName: "newspaper.fill", defaultPriceUSD: 4.00, suggestedCycle: .weekly),
    ]

    static let quickStartKeys: [String] = [
        "netflix", "spotify", "prime_video", "icloud_plus", "chatgpt_plus"
    ]

    static var quickStartServices: [CatalogService] {
        quickStartKeys.compactMap { key in
            all.first(where: { $0.key == key })
        }
    }

    static let customIcons: [String] = [
        "creditcard.fill", "tv.fill", "film.fill", "music.note", "headphones",
        "gamecontroller.fill", "sparkles", "brain.head.profile", "icloud.fill",
        "figure.run", "dumbbell.fill", "heart.fill", "graduationcap.fill",
        "lock.shield.fill", "cart.fill", "bag.fill", "takeoutbag.and.cup.and.straw.fill",
        "newspaper.fill", "camera.fill", "envelope.fill", "bolt.fill", "terminal.fill"
    ]

    static func services(in category: ServiceCategory) -> [CatalogService] {
        all.filter { $0.category == category }
    }
}
