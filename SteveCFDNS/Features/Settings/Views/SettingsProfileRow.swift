import SwiftUI

/// Apple Settings-style account hero row at the top of Settings.
struct SettingsProfileRow: View {
    enum Content {
        case loading(title: String)
        case profile(UserProfile, accountSummary: String)
        case fallback(title: String, subtitle: String)
    }

    let content: Content

    @ScaledMetric private var avatarSize: CGFloat = 60

    var body: some View {
        HStack(spacing: 14) {
            avatar
            details
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var avatar: some View {
        switch content {
        case .loading:
            Circle()
                .fill(Color.secondary.opacity(0.14))
                .frame(width: avatarSize, height: avatarSize)
                .overlay {
                    ProgressView()
                }
                .accessibilityHidden(true)

        case .profile(let profile, _):
            monogramAvatar(
                text: Self.initials(for: profile.displayName),
                tint: .orange
            )

        case .fallback(let title, _):
            monogramAvatar(
                text: Self.initials(for: title),
                tint: .gray
            )
        }
    }

    private func monogramAvatar(text: String?, tint: Color) -> some View {
        ZStack {
            Circle()
                .fill(tint.gradient)

            if let text {
                Text(text)
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .foregroundStyle(.white)
            } else {
                Image(systemName: "person.fill")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: avatarSize, height: avatarSize)
        .overlay {
            Circle()
                .strokeBorder(.primary.opacity(0.08), lineWidth: 0.5)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var details: some View {
        VStack(alignment: .leading, spacing: 2) {
            switch content {
            case .loading(let title):
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(L10n.loading)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

            case .profile(let profile, let accountSummary):
                Text(profile.displayName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(profile.email)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(accountSummary)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .padding(.top, 1)

            case .fallback(let title, let subtitle):
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .alignmentGuide(.listRowSeparatorLeading) { dimensions in
            dimensions[.leading]
        }
    }

    private static func initials(for name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let parts = trimmed.split(whereSeparator: \.isWhitespace)
        if parts.count >= 2,
           let first = parts.first?.first,
           let last = parts.last?.first,
           first.isASCII && last.isASCII {
            return "\(first)\(last)".uppercased()
        }
        return String(trimmed.prefix(1)).uppercased()
    }
}

#Preview {
    Form {
        Section {
            NavigationLink {} label: {
                SettingsProfileRow(content: .profile(
                    UserProfile(
                        id: "preview-user-id",
                        email: "dev@ssurge.me",
                        username: "surgeee",
                        firstName: "Steve",
                        lastName: "Zhou",
                        telephone: nil,
                        country: nil,
                        zipcode: nil,
                        suspended: false,
                        twoFactorEnabled: true
                    ),
                    accountSummary: "\(L10n.settingsAccountManagement) · \(L10n.settingsAccountCount(2))"
                ))
            }
        }
        Section {
            SettingsProfileRow(content: .loading(title: "Cloudflare Account"))
        }
        Section {
            NavigationLink {} label: {
                SettingsProfileRow(content: .fallback(
                    title: "Cloudflare Account",
                    subtitle: "\(L10n.settingsAccountManagement) · \(L10n.settingsAccountCount(1))"
                ))
            }
        } footer: {
            Text(L10n.settingsProfilePermissionDenied)
        }
    }
}
