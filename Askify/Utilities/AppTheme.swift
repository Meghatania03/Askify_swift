//
//  AppTheme.swift
//  Askify
//
//  Central theme: colors, gradients, and view modifiers for a polished UI.
//  Automatically supports light and dark mode via adaptive UIColor.
//

import SwiftUI

// MARK: - Theme Manager
/// Controls light/dark/system appearance. Stored in UserDefaults so it persists.
final class ThemeManager: ObservableObject {
    enum Appearance: String, CaseIterable, Identifiable {
        case system = "System"
        case light  = "Light"
        case dark   = "Dark"
        var id: String { rawValue }
    }
    
    @AppStorage("userAppearance") var appearance: Appearance = .system
    
    /// Returns nil for system (follows device), otherwise the explicit scheme.
    var preferredColorScheme: ColorScheme? {
        switch appearance {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Adaptive Colors
extension Color {
    // Primary accent gradient endpoints
    static let accentStart = Color(red: 0.38, green: 0.36, blue: 0.90)
    static let accentEnd   = Color(red: 0.62, green: 0.28, blue: 0.88)
    
    // Semantic vote colors
    static let upvoteOrange   = Color.orange
    static let downvoteBlue   = Color(red: 0.40, green: 0.52, blue: 1.0)
    static let neutralVote    = Color.gray.opacity(0.5)
    
    // Card surface that adapts to light/dark
    static let cardSurface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1)
            : UIColor.white
    })
    
    // Subtle divider
    static let subtleDivider = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.08)
            : UIColor.black.withAlphaComponent(0.06)
    })
    
    // Main accent gradient as a LinearGradient
    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [.accentStart, .accentEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Card Modifier
/// Gives any view an elevated card appearance with adaptive shadow.
struct CardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(
                color: colorScheme == .dark ? .clear : .black.opacity(0.07),
                radius: 10, x: 0, y: 4
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.subtleDivider, lineWidth: colorScheme == .dark ? 1 : 0)
            )
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardModifier())
    }
}

// MARK: - Gradient Button Style
/// A bold gradient button used for primary actions (Post, Submit, etc.).
struct GradientButtonStyle: ButtonStyle {
    var isEnabled: Bool = true
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                isEnabled
                    ? AnyShapeStyle(Color.accentGradient)
                    : AnyShapeStyle(Color.gray.opacity(0.4))
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Tag Pill
/// A small rounded pill for displaying tags.
struct TagPill: View {
    let text: String
    
    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.accentEnd.opacity(0.12))
            .foregroundColor(.accentEnd)
            .clipShape(Capsule())
    }
}

// MARK: - Array Chunking Utility
extension Array {
    /// Splits an array into chunks of a given size.
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
