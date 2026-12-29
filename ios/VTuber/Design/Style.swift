import SwiftUI
import Foundation

/// The browser runs a single Swift worker. On that target update at the
/// script’s observation cadence without interpolating every view in the list.
func transitionMotion(_ duration: Double, reduced: Bool) -> Animation? {
    #if os(iOS)
    return reduced ? nil : .easeInOut(duration: duration)
    #else
    return nil
    #endif
}

#if !os(iOS)
/// Keep the first response to a tap small in the single-threaded viewer.
/// Delay construction, not just visibility. The caller supplies the same
/// views the native app uses. A quick dismissal cancels pending work.
struct PreviewSection<Content: View>: View {
    let title: String
    let height: CGFloat
    let delay: UInt64
    @ViewBuilder let content: () -> Content
    @State private var ready = false

    var body: some View {
        Group {
            if ready {
                content()
            } else {
                Text(title).font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity).frame(height: height)
            }
        }
        .task {
            guard !ready else { return }
            do {
                try await Task.sleep(nanoseconds: delay * 1_000_000)
                try Task.checkCancellation()
                ready = true
            } catch { /* The section was dismissed. */ }
        }
    }
}
#endif

extension Color {
    init(hex: String) {
        let rgb = UInt32(hex, radix: 16) ?? 0x517db3
        self.init(red: Double((rgb >> 16) & 255) / 255,
                  green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

struct Palette {
    let dark: Bool
    init(_ scheme: ColorScheme) { dark = scheme == .dark }

    var now: Color { Color(hex: dark ? "5CC3FB" : "006F9F") }
    var music: Color { Color(hex: dark ? "FF667B" : "D00624") }
    var rise: Color { Color(hex: dark ? "53D4AA" : "00795A") }
    var down: Color { Color(hex: dark ? "FFABA8" : "BE2C37") }
    var selection: Color { dark ? Color(hex: "17171D") : Color.white }
    var loss: Color { Color(hex: dark ? "BBA4FF" : "7452BA") }
    var canvas: Color { Color(hex: dark ? "101014" : "F2F2F7") }
    var paper: Color { Color(hex: dark ? "202025" : "FFFFFF") }
    var subtle: Color { Color(hex: dark ? "303037" : "F6F6F9") }
    var track: Color { Color.primary.opacity(dark ? 0.12 : 0.065) }
    var secondary: Color { Color(hex: dark ? "BEBEC8" : "64646D") }
    func accent(_ metric: Metric) -> Color { metric.isNow ? now : music }
    func change(_ n: Count) -> Color { n > 0 ? rise : (n < 0 ? down : secondary) }

    /// Preserve each member's hue while maintaining contrast on the card.
    func member(_ person: Artist, label: Bool = false) -> Color {
        let rgb = UInt32(person.color, radix: 16) ?? 0x6a98d0
        let r = Double((rgb >> 16) & 255) / 255
        let g = Double((rgb >> 8) & 255) / 255
        let b = Double(rgb & 255) / 255
        let brightness = 0.299 * r + 0.587 * g + 0.114 * b
        let factor = dark ? max(0, ((label ? 0.77 : 0.64) - brightness) / max(0.01, 1 - brightness))
                          : min(1, (label ? 0.38 : 0.68) / max(0.01, brightness))
        // Small labels also sit on tinted portraits and inset chart cards.
        // Keep the source hue for bars while giving text extra contrast.
        func adjust(_ v: Double) -> Double {
            dark ? v + (1 - v) * factor : v * factor * (label ? 0.84 : 1)
        }
        return Color(red: adjust(r), green: adjust(g), blue: adjust(b))
    }
}

extension View {
    func panel(_ color: Color, radius: CGFloat = 17) -> some View {
        background(color, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    @ViewBuilder func scrollIf(_ enabled: Bool) -> some View {
        if enabled {
            ScrollView(.vertical, showsIndicators: false) { self }
        } else {
            self
        }
    }
}

struct Portrait: View {
    let artist: Artist
    var size: CGFloat = 40
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { Palette(scheme) }

    private var initials: some View {
        let hue = Color(hex: artist.color)
        return Text(String(artist.name.prefix(1)))
            .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
            .foregroundStyle(palette.member(artist, label: true))
            .frame(width: size, height: size)
            .background(hue.opacity(0.22), in: Circle())
    }

    var body: some View {
        #if os(iOS)
        Group {
            if let url = URL(string: "https://hololive.hololivepro.com/wp-content/" + artist.avatar) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else { initials }
                }
            } else { initials }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
        #else
        initials.accessibilityHidden(true)
        #endif
    }
}

/// Scripting's pill switches. Give the whole 44-point cell a hit area.
struct PillPicker: View {
    let labels: [String]
    let selected: Int
    let tint: Color
    let choose: (Int) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        HStack(spacing: 0) {
            ForEach(labels.indices, id: \.self) { index in
                let active = index == selected
                Button {
                    guard !active else { return }
                    withAnimation(transitionMotion(0.2, reduced: reduce)) { choose(index) }
                } label: {
                    Text(labels[index])
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.72)
                        .foregroundStyle(active ? Palette(scheme).selection : Color.primary)
                        .padding(.horizontal, 3)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(active ? tint : Color.clear, in: Capsule())
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(.horizontal, 3)
        .background(Capsule().fill(Palette(scheme).track).padding(.vertical, 3))
    }
}

struct IconButton: View {
    let icon: String
    let title: String
    let color: Color
    var filled = false
    let perform: () -> Void

    var body: some View {
        Button(action: perform) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 35, height: 35)
                .foregroundStyle(color)
                .background(filled ? color.opacity(0.11) : Color.clear, in: Circle())
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct EmptyNote: View {
    let icon: String
    let title: String
    let detail: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.title).foregroundStyle(Palette(scheme).secondary)
            Text(title).font(.headline)
            Text(detail).font(.subheadline).foregroundStyle(Palette(scheme).secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(24).panel(Palette(scheme).paper)
    }
}
