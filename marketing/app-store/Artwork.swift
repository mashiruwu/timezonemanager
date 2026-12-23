// App Store artwork: vector shapes and text around a photo of the real app.
// Built by compose.sh, which adds the app's own TZMascot drawing.
import AppKit
import SwiftUI

struct Content: Decodable {
    struct Chips: Decodable { let now: String; let later: String; let best: String; let time: String }
    let locale: String
    let headlines: [String: [String]]
    let chips: Chips
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let ink = Color(hex: 0x13151A)
    static let brand = Color(hex: 0x2F6BF0)
    static let brandLight = Color(hex: 0x6D97F5)
    static let mint = Color(hex: 0xCFF5DF)
    static let lavender = Color(hex: 0xE6E9FF)
    static let peach = Color(hex: 0xFFD9BD)
    static let butter = Color(hex: 0xFFE89A)
    static let sun = Color(hex: 0xFFC53D)
    static let night = Color(hex: 0x2C3263)
    static let success = Color(hex: 0x1F9D55)
}

/// Only what the mascot needs from the app's design tokens.
enum TZDesign {
    enum Colors { static let primary = Color.brand }
    enum Illustration {
        static let moon = Color(hex: 0xF4F1FF)
        static let night = Color.night
        static let sun = Color.sun
        static let peach = Color.peach
        static let mint = Color(hex: 0xA9E8C0)
        static let lavender = Color(hex: 0xD0D5FF)
    }
    enum Motion { static let reduceMotion = true }
}

extension Font {
    static func tz(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font { .system(size: size, weight: weight, design: .rounded) }
}

struct Phone: View {
    let screen: NSImage
    let width: CGFloat
    var body: some View {
        let bezel = width * 0.026
        let radius = width * 0.155
        Image(nsImage: screen).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            .frame(width: width - bezel * 2)
            .clipShape(RoundedRectangle(cornerRadius: radius - bezel, style: .continuous))
            .overlay(alignment: .top) { Capsule().fill(.black).frame(width: width * 0.29, height: width * 0.085).padding(.top, width * 0.032) }
            .padding(bezel)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: .ink.opacity(0.22), radius: 26, y: 14)
    }
}

/// A large soft card in the background.
struct BackCard: View {
    let color: Color
    let size: CGSize
    let angle: Double
    var body: some View {
        RoundedRectangle(cornerRadius: 44, style: .continuous).fill(color)
            .frame(width: size.width, height: size.height).rotationEffect(.degrees(angle))
    }
}

/// A white sticker with soft shadow.
struct Sticker<Inner: View>: View {
    @ViewBuilder let inner: () -> Inner
    var body: some View {
        inner()
            .padding(12)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .ink.opacity(0.14), radius: 10, y: 6)
    }
}

struct FlagTile: View {
    let flag: String
    let time: String
    let tint: Color
    var body: some View {
        Sticker {
            VStack(spacing: 4) {
                Text(verbatim: flag).font(.system(size: 26)).frame(width: 52, height: 44)
                    .background(tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(verbatim: time).font(.tz(15, .heavy)).foregroundStyle(Color.ink)
            }
        }
    }
}

struct Chip: View {
    let text: String
    var filled = true
    var body: some View {
        Text(verbatim: text).font(.tz(17, .heavy))
            .foregroundStyle(filled ? .white : Color.brand)
            .padding(.horizontal, 16).padding(.vertical, 9)
            .background(filled ? Color.brand : .white, in: Capsule())
            .shadow(color: .ink.opacity(0.14), radius: 8, y: 4)
    }
}

/// A mini day bar: night, dusk, day, with a work band and a "now" mark.
struct DayBar: View {
    var mark: CGFloat = 0.42
    var body: some View {
        Sticker {
            ZStack(alignment: .leading) {
                Capsule().fill(Color.night)
                Capsule().fill(Color.peach).frame(width: 120).offset(x: 30)
                Capsule().fill(Color.butter).frame(width: 84).offset(x: 48)
                Capsule().fill(Color.white).frame(width: 4, height: 22).offset(x: 180 * mark)
            }
            .frame(width: 180, height: 12)
        }
    }
}

struct CheckBadge: View {
    var body: some View {
        ZStack {
            Circle().fill(Color.success)
            Path { p in p.move(to: CGPoint(x: 15, y: 27)); p.addLine(to: CGPoint(x: 23, y: 35)); p.addLine(to: CGPoint(x: 37, y: 18)) }
                .stroke(.white, style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round)).frame(width: 52, height: 52)
        }
        .frame(width: 52, height: 52).shadow(color: .ink.opacity(0.18), radius: 8, y: 4)
    }
}

struct Pin: View {
    var body: some View {
        ZStack {
            Path { p in
                p.addArc(center: CGPoint(x: 30, y: 28), radius: 26, startAngle: .degrees(150), endAngle: .degrees(30), clockwise: false)
                p.addLine(to: CGPoint(x: 30, y: 78)); p.closeSubpath()
            }.fill(Color(hex: 0xF25C54))
            Circle().fill(.white).frame(width: 20).offset(y: -11)
        }
        .frame(width: 60, height: 80).shadow(color: .ink.opacity(0.18), radius: 8, y: 4)
    }
}

struct Moon: View {
    var body: some View {
        // A crescent: the bite is cut out, so it works on any background.
        ZStack {
            Circle().fill(Color(hex: 0xF4F1FF)).frame(width: 64)
            Circle().frame(width: 54).offset(x: 18, y: -10).blendMode(.destinationOut)
        }
        .compositingGroup()
        .frame(width: 70, height: 70)
    }
}

struct Sun: View {
    var body: some View {
        ZStack {
            Circle().fill(Color.sun.opacity(0.3)).frame(width: 84)
            Circle().fill(Color.sun).frame(width: 56)
        }
    }
}

struct Theme {
    let background: Color, left: Color, right: Color
    var title = Color.ink
    static let shots: [(name: String, theme: Theme)] = [
        ("world", Theme(background: .brand, left: .brandLight, right: .mint, title: .white)),
        ("bestTime", Theme(background: .mint, left: Color(hex: 0xA9E8C0), right: .butter)),
        ("plan", Theme(background: .butter, left: Color(hex: 0xF5D34D), right: .peach)),
        ("addCity", Theme(background: .peach, left: Color(hex: 0xFFC597), right: .lavender)),
        ("world-dark", Theme(background: .night, left: Color(hex: 0x3D447F), right: .brand, title: .white)),
    ]
}

struct Artwork: View {
    let shot: String
    let theme: Theme
    let content: Content
    let screen: NSImage

    private var headline: [String] { content.headlines[shot] ?? [] }

    /// One size for every line: the largest at which the longest line fits.
    private var headlineSize: CGFloat {
        let system = NSFont.systemFont(ofSize: 100, weight: .black)
        let font = system.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 100) } ?? system
        let longest = headline.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 1
        return min(44, 388 / longest * 100)
    }

    private var header: some View {
        ZStack(alignment: .top) {
            VStack(spacing: -2) {
                ForEach(headline, id: \.self) { Text($0).font(.tz(headlineSize, .black)).lineLimit(1).fixedSize() }
            }
            .foregroundStyle(theme.title).frame(width: 440).padding(.top, 60)
            drawings
        }
        .frame(width: 440, height: 336, alignment: .top)
    }

    @ViewBuilder private var drawings: some View {
        let c = content.chips
        switch shot {
        case "bestTime":
            Sticker { Text(verbatim: c.time).font(.tz(20, .black)).foregroundStyle(Color.ink) }
                .rotationEffect(.degrees(-8)).offset(x: -150, y: 226)
            Chip(text: c.best).rotationEffect(.degrees(7)).offset(x: 142, y: 206)
            CheckBadge().offset(x: 172, y: 262)
            TZMascot(mood: .celebrating, size: 170, animated: false).offset(y: 166)
        case "plan":
            Chip(text: c.now, filled: false).rotationEffect(.degrees(-7)).offset(x: -158, y: 214)
            Chip(text: c.later).rotationEffect(.degrees(6)).offset(x: 154, y: 206)
            Sun().scaleEffect(0.7).offset(x: -150, y: 262)
            Moon().scaleEffect(0.7).offset(x: 160, y: 258)
            TZMascot(mood: .thinking, size: 170, animated: false).offset(y: 166)
        case "addCity":
            Pin().rotationEffect(.degrees(-10)).offset(x: -150, y: 200)
            FlagTile(flag: "🇵🇹", time: "13:41", tint: .lavender).rotationEffect(.degrees(8)).offset(x: 150, y: 196)
            TZMascot(mood: .greeting, size: 170, animated: false).offset(y: 166)
        case "world-dark":
            Moon().offset(x: -150, y: 200)
            ForEach([CGPoint(x: -100, y: 170), CGPoint(x: 120, y: 180), CGPoint(x: 175, y: 250), CGPoint(x: -185, y: 270), CGPoint(x: 90, y: 270)], id: \.x) {
                Circle().fill(.white.opacity(0.8)).frame(width: 7).offset(x: $0.x, y: $0.y)
            }
            FlagTile(flag: "🇯🇵", time: "21:41", tint: Color(hex: 0x2A2F5E)).rotationEffect(.degrees(8)).offset(x: 150, y: 208)
            TZMascot(mood: .greeting, size: 170, animated: false).offset(y: 166)
        default:
            FlagTile(flag: "🇧🇷", time: "9:41", tint: .mint).rotationEffect(.degrees(-9)).offset(x: -156, y: 200)
            FlagTile(flag: "🇬🇧", time: "12:41", tint: .lavender).rotationEffect(.degrees(8)).offset(x: 156, y: 196)
            TZMascot(mood: .greeting, size: 180, animated: false).offset(y: 160)
        }
    }

    var body: some View {
        let size = CGSize(width: 440, height: 956)
        ZStack(alignment: .top) {
            theme.background
            BackCard(color: theme.left, size: CGSize(width: 330, height: 430), angle: -16).offset(x: -size.width * 0.43, y: 323)
            BackCard(color: theme.right, size: CGSize(width: 320, height: 420), angle: 17).offset(x: size.width * 0.44, y: 450)
            Phone(screen: screen, width: 348).offset(y: 336)
            header
        }
        .frame(width: size.width, height: size.height).clipped()
        .environment(\.locale, Locale(identifier: content.locale))
        .environment(\.colorScheme, .light)
    }
}

@main
struct Compose {
    @MainActor static func write(_ view: some View, scale: CGFloat, to path: String) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        renderer.isOpaque = true // App Store rejects transparency.
        guard let image = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
        let url = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try png.write(to: url)
        print("\(path) \(image.width)x\(image.height)")
    }

    @MainActor static func main() throws {
        let arguments = CommandLine.arguments // content.json, screens dir, out dir
        let all = try JSONDecoder().decode([String: Content].self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))
        for (language, content) in all.sorted(by: { $0.key < $1.key }) {
            for (index, item) in Theme.shots.enumerated() {
                let photo = "\(arguments[2])/\(language)-\(item.name).png"
                guard let screen = NSImage(contentsOfFile: photo) else { print("missing \(photo)"); continue }
                try write(Artwork(shot: item.name, theme: item.theme, content: content, screen: screen), scale: 3,
                          to: "\(arguments[3])/\(language)/\(index + 1)-\(item.name).png")
            }
        }
    }
}
