import Foundation
import SwiftUI
import UIKit

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(AppTheme.primary.opacity(configuration.isPressed ? 0.82 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(AppTheme.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(AppTheme.primarySoft.opacity(configuration.isPressed ? 0.8 : 1))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.primary.opacity(0.18), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct AppTextField: View {
    let title: String
    @Binding var text: String
    var icon: String
    var isSecure = false
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(AppTheme.primary)

                if isSecure {
                    SecureField(title, text: $text)
                } else {
                    TextField(title, text: $text)
                        .textInputAutocapitalization(.never)
                        .keyboardType(keyboard)
                }
            }
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(AppTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

struct FieldCard<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)

            content
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SectionHeader: View {
    let title: String
    let subtitle: String?
    let actionTitle: String?

    init(title: String, subtitle: String? = nil, actionTitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
    }

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)

                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Spacer()

            if let actionTitle {
                Text(actionTitle)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
            }
        }
    }
}

struct BusinessImageView: View {
    let business: BusinessModel
    var height: CGFloat
    @ObservedObject private var imageStore = LocalImageStore.shared

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                let _ = imageStore.version
                if let imagenLocal = LocalImageStore.shared.imagenNegocioLocal(negocioId: business.id) {
                    Image(uiImage: imagenLocal)
                        .resizable()
                        .scaledToFill()
                } else if let imageURL = business.imageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            fallbackImage
                        }
                    }
                } else {
                    fallbackImage
                }
            }
            .frame(width: proxy.size.width, height: height)
            .clipped()
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
    }

    private var fallbackImage: some View {
        Group {
            if business.imageName.isEmpty {
                ZStack {
                    Rectangle()
                        .fill(AppTheme.primarySoft)

                    VStack(spacing: 10) {
                        Image(systemName: iconoPlaceholder)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(AppTheme.primary)

                        Text(textoPlaceholder)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.primary.opacity(0.9))
                            .lineLimit(1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(20)
                }
            } else {
                Image(business.imageName)
                    .resizable()
                    .scaledToFill()
            }
        }
    }

    private var iconoPlaceholder: String {
        let categoria = business.categoryName.lowercased()

        if categoria.contains("barber") {
            return "scissors"
        }
        if categoria.contains("clin") || categoria.contains("consult") {
            return "cross.case"
        }
        if categoria.contains("spa") {
            return "drop"
        }
        if categoria.contains("estet") {
            return "sparkles"
        }
        if categoria.contains("taller") {
            return "wrench.and.screwdriver"
        }

        return "building.2"
    }

    private var textoPlaceholder: String {
        let categoria = business.categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        return categoria.isEmpty ? "Sin imagen" : categoria
    }
}

struct AvatarView: View {
    let profile: Profile?
    var size: CGFloat = 92
    @ObservedObject private var imageStore = LocalImageStore.shared

    var body: some View {
        Group {
            let _ = imageStore.version
            if let usuarioId = profile?.id,
               let imagenLocal = LocalImageStore.shared.avatarLocal(usuarioId: usuarioId) {
                Image(uiImage: imagenLocal)
                    .resizable()
                    .scaledToFill()
            } else if let avatar = profile?.avatarURL, let url = URL(string: avatar) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        fallback
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var fallback: some View {
        Circle()
            .fill(AppTheme.primarySoft)
            .overlay {
                Text(iniciales)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
            }
    }

    private var iniciales: String {
        let nombre = profile?.fullName ?? "Open Place"
        let valor = nombre
            .split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
            .map(String.init)
            .joined()

        return valor.isEmpty ? "OP" : valor.uppercased()
    }
}

struct BusinessCard: View {
    let business: BusinessModel
    let slots: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            BusinessImageView(business: business, height: 180)

            VStack(alignment: .leading, spacing: 8) {
                Text(business.name)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .layoutPriority(1)

                Text("\(business.categoryName) | \(business.city)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)

                Text(business.description)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Label(String(format: "%.1f", business.rating), systemImage: "star.fill")
                    Label("Citas hoy", systemImage: "calendar")
                }
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.primary)

                if !slots.isEmpty {
                    LazyVGrid(
                        columns: Array(
                            repeating: GridItem(.flexible(), spacing: 8, alignment: .leading),
                            count: min(slots.count, 4)
                        ),
                        alignment: .leading,
                        spacing: 8
                    ) {
                        ForEach(Array(slots.enumerated()), id: \.offset) { _, slot in
                            Text(slot)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 8)
                                .background(AppTheme.primarySoft)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 12, y: 6)
    }
}

struct CompactBusinessRow: View {
    let business: BusinessModel

    var body: some View {
        HStack(spacing: 14) {
            BusinessImageView(business: business, height: 88)
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(business.name)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))

                Text(business.categoryName)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)

                Label(business.city, systemImage: "location")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            VStack(spacing: 6) {
                Label(String(format: "%.1f", business.rating), systemImage: "star.fill")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.primary)
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppTheme.textSecondary)
                    .offset(y: 1)
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct AppointmentCard: View {
    let title: String
    let subtitle: String
    let status: String
    var accent: Color = AppTheme.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                Spacer()
                Text(status)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(accent.opacity(0.14))
                    .clipShape(Capsule())
            }

            Text(subtitle)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct StatusBadge: View {
    let status: AppointmentStatus

    var body: some View {
        Text(status.title)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
    }

    private var color: Color {
        switch status {
        case .pending:
            return AppTheme.warning
        case .confirmed:
            return AppTheme.primary
        case .cancelled:
            return AppTheme.danger
        }
    }
}
