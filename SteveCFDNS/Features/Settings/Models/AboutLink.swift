import SwiftUI

/// An external destination shown as a row on the About screens.
struct AboutLink: Identifiable {
    enum Icon {
        case asset(String)
        case symbol(String, tint: Color)
    }

    let title: String
    var subtitle: String? = nil
    let icon: Icon
    let url: URL?

    var id: String { title }

    static var social: [AboutLink] {
        [
            AboutLink(
                title: L10n.About.followTwitter,
                subtitle: L10n.About.getUpdates,
                icon: .asset("symbol.twitter.icon"),
                url: URL(string: "https://twitter.com/st7evechou")
            ),
            AboutLink(
                title: L10n.About.joinTelegram,
                subtitle: L10n.About.chatCommunity,
                icon: .asset("Telegramicon"),
                url: URL(string: "https://t.me/st7evee")
            ),
            AboutLink(
                title: L10n.About.feedback,
                subtitle: L10n.About.sendEmail,
                icon: .asset("Mail"),
                url: URL(string: "mailto:zxfccmm@gmail.com?subject=Feedback%20for%20SteveCFDNS")
            )
        ]
    }

    static var acknowledgements: [AboutLink] {
        [
            AboutLink(
                title: "Cloudflare API",
                subtitle: L10n.About.cloudflareAPIDesc,
                icon: .symbol("cloud.fill", tint: .orange),
                url: URL(string: "https://api.cloudflare.com/")
            ),
            AboutLink(
                title: "SwiftUI",
                subtitle: L10n.About.swiftuiDesc,
                icon: .symbol("swift", tint: .red),
                url: URL(string: "https://developer.apple.com/xcode/swiftui/")
            ),
            AboutLink(
                title: "Keychain Services",
                subtitle: L10n.About.keychainDesc,
                icon: .symbol("key.fill", tint: .gray),
                url: URL(string: "https://developer.apple.com/documentation/security/keychain_services")
            )
        ]
    }
}
