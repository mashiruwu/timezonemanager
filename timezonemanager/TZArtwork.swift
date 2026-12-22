import SwiftUI

// All artwork is drawn in code with token colours, so it follows dark mode,
// increased contrast and any size. Decorative artwork is hidden from VoiceOver.

// MARK: - Mascot

/// "Tico", a little alarm-clock buddy. Appears only at moments that matter
/// (onboarding, empty state, Pro unlocked).
struct TZMascot: View {
    enum Mood { case greeting, thinking, celebrating }

    var mood: Mood = .greeting
    var size: CGFloat = 120
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !animated || TZDesign.Motion.reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let lift: CGFloat = {
                guard animated, !TZDesign.Motion.reduceMotion else { return 0 }
                switch mood {
                case .celebrating: return CGFloat(abs(sin(t * 4))) * size * 0.1
                default: return CGFloat((sin(t * 2.2) + 1) * 3) * size / 120
                }
            }()
            Canvas { ctx, canvasSize in
                draw(in: &ctx, size: canvasSize, time: t)
            }
            .offset(y: -lift)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func draw(in ctx: inout GraphicsContext, size s: CGSize, time: TimeInterval) {
        let w = s.width
        let c = CGPoint(x: w / 2, y: w * 0.56)
        let r = w * 0.34
        let primary = TZDesign.Colors.primary
        let face = TZDesign.Illustration.moon
        let ink = TZDesign.Illustration.night

        // Shadow
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.8, y: w * 0.93, width: r * 1.6, height: w * 0.05)),
                 with: .color(.black.opacity(0.08)))

        // Feet
        for dx in [-0.55, 0.55] {
            var foot = Path()
            foot.move(to: CGPoint(x: c.x + r * dx * 0.75, y: c.y + r * 0.8))
            foot.addLine(to: CGPoint(x: c.x + r * dx * 1.05, y: c.y + r * 1.12))
            ctx.stroke(foot, with: .color(primary), style: StrokeStyle(lineWidth: w * 0.05, lineCap: .round))
        }

        // Bells
        for (dx, angle) in [(-0.62, -0.5), (0.62, 0.5)] {
            let bellCenter = CGPoint(x: c.x + r * dx, y: c.y - r * 0.92)
            var bell = Path(ellipseIn: CGRect(x: -r * 0.32, y: -r * 0.22, width: r * 0.64, height: r * 0.44))
            bell = bell.applying(CGAffineTransform(rotationAngle: angle)
                .concatenating(CGAffineTransform(translationX: bellCenter.x, y: bellCenter.y)))
            ctx.fill(bell, with: .color(TZDesign.Illustration.sun))
        }
        // Knob
        ctx.fill(Path(roundedRect: CGRect(x: c.x - r * 0.08, y: c.y - r * 1.22, width: r * 0.16, height: r * 0.26),
                      cornerRadius: r * 0.05), with: .color(primary))

        // Body + face
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(primary))
        let fr = r * 0.8
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - fr, y: c.y - fr, width: fr * 2, height: fr * 2)), with: .color(face))

        // Hour ticks
        for i in 0..<12 where i % 3 == 0 {
            let a = Double(i) / 12 * .pi * 2
            let p1 = CGPoint(x: c.x + sin(a) * fr * 0.8, y: c.y - cos(a) * fr * 0.8)
            let p2 = CGPoint(x: c.x + sin(a) * fr * 0.92, y: c.y - cos(a) * fr * 0.92)
            var tick = Path(); tick.move(to: p1); tick.addLine(to: p2)
            ctx.stroke(tick, with: .color(ink.opacity(0.25)), style: StrokeStyle(lineWidth: w * 0.018, lineCap: .round))
        }

        // Eyes
        let eyeY = c.y - fr * 0.12
        let eyeDX = fr * 0.36
        switch mood {
        case .celebrating:
            for dx in [-eyeDX, eyeDX] {
                var eye = Path()
                eye.move(to: CGPoint(x: c.x + dx - fr * 0.12, y: eyeY + fr * 0.04))
                eye.addQuadCurve(to: CGPoint(x: c.x + dx + fr * 0.12, y: eyeY + fr * 0.04),
                                 control: CGPoint(x: c.x + dx, y: eyeY - fr * 0.14))
                ctx.stroke(eye, with: .color(ink), style: StrokeStyle(lineWidth: w * 0.03, lineCap: .round))
            }
        case .greeting, .thinking:
            let blink = (time.truncatingRemainder(dividingBy: 4.2)) < 0.12
            let lookUp: CGFloat = mood == .thinking ? -fr * 0.06 : 0
            for dx in [-eyeDX, eyeDX] {
                let h = blink ? fr * 0.04 : fr * 0.2
                ctx.fill(Path(ellipseIn: CGRect(x: c.x + dx - fr * 0.08, y: eyeY - h / 2 + lookUp,
                                                width: fr * 0.16, height: h)),
                         with: .color(ink))
            }
        }

        // Cheeks
        for dx in [-fr * 0.58, fr * 0.58] {
            ctx.fill(Path(ellipseIn: CGRect(x: c.x + dx - fr * 0.1, y: eyeY + fr * 0.14, width: fr * 0.2, height: fr * 0.11)),
                     with: .color(TZDesign.Illustration.peach))
        }

        // Mouth
        let mouthY = c.y + fr * 0.3
        switch mood {
        case .thinking:
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - fr * 0.07, y: mouthY - fr * 0.05, width: fr * 0.14, height: fr * 0.12)),
                     with: .color(ink))
        case .greeting, .celebrating:
            let wide: CGFloat = mood == .celebrating ? 0.26 : 0.18
            var mouth = Path()
            mouth.move(to: CGPoint(x: c.x - fr * wide, y: mouthY - fr * 0.04))
            mouth.addQuadCurve(to: CGPoint(x: c.x + fr * wide, y: mouthY - fr * 0.04),
                               control: CGPoint(x: c.x, y: mouthY + fr * (mood == .celebrating ? 0.34 : 0.22)))
            if mood == .celebrating {
                mouth.closeSubpath()
                ctx.fill(mouth, with: .color(ink))
            } else {
                ctx.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: w * 0.028, lineCap: .round))
            }
        }

        // Sparkles when celebrating
        if mood == .celebrating {
            let spots: [(CGFloat, CGFloat, Color)] = [
                (0.12, 0.28, TZDesign.Illustration.sun), (0.88, 0.22, TZDesign.Illustration.peach),
                (0.9, 0.62, TZDesign.Illustration.mint), (0.08, 0.66, TZDesign.Illustration.lavender)
            ]
            for (i, spot) in spots.enumerated() {
                let pulse = 0.7 + 0.3 * sin(time * 3 + Double(i))
                ctx.fill(sparkle(center: CGPoint(x: w * spot.0, y: w * spot.1), radius: w * 0.05 * pulse), with: .color(spot.2))
            }
        }
    }

    private func sparkle(center: CGPoint, radius: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: center.x, y: center.y - radius))
        p.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: center)
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: center)
        p.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: center)
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: center)
        return p
    }
}

// MARK: - Day / night sky

enum DayPhase {
    case night, dawn, day, dusk

    init(hour: Double) {
        switch hour {
        case 6..<8: self = .dawn
        case 8..<18: self = .day
        case 18..<20: self = .dusk
        default: self = .night
        }
    }

    var isDark: Bool { self == .night }
}

/// Hero artwork: sky that follows the local hour, with the sun or moon on an arc and hills.
struct TZSkyArtwork: View {
    let hour: Double

    var body: some View {
        Canvas { ctx, size in
            let phase = DayPhase(hour: hour)
            let rect = CGRect(origin: .zero, size: size)

            // Sky
            let top: Color
            let bottom: Color
            switch phase {
            case .night: top = TZDesign.Illustration.night; bottom = TZDesign.Illustration.night.opacity(0.85)
            case .dawn: top = TZDesign.Illustration.daySky; bottom = TZDesign.Illustration.dusk
            case .day: top = TZDesign.Illustration.daySky; bottom = TZDesign.Illustration.daySky.opacity(0.7)
            case .dusk: top = TZDesign.Illustration.lavender; bottom = TZDesign.Illustration.dusk
            }
            ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [top, bottom]),
                                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))

            // Stars at night
            if phase == .night {
                let stars: [(CGFloat, CGFloat, CGFloat)] = [
                    (0.08, 0.2, 1.6), (0.22, 0.12, 1.1), (0.36, 0.3, 1.4), (0.55, 0.1, 1.2),
                    (0.7, 0.26, 1.7), (0.86, 0.14, 1.1), (0.94, 0.36, 1.3), (0.46, 0.42, 1.0)
                ]
                for s in stars {
                    let r = s.2
                    ctx.fill(Path(ellipseIn: CGRect(x: size.width * s.0 - r, y: size.height * s.1 - r, width: r * 2, height: r * 2)),
                             with: .color(TZDesign.Illustration.moon.opacity(0.85)))
                }
            }

            // Sun / moon along an arc: daytime 6→18 for the sun, 18→6 for the moon.
            let progress: Double = {
                if (6..<18).contains(hour) { return (hour - 6) / 12 }
                let h = hour >= 18 ? hour - 18 : hour + 6
                return h / 12
            }()
            // Keep the sun/moon on the right half so it never sits behind the clock text.
            let x = size.width * (0.5 + 0.42 * progress)
            let y = size.height * (0.62 - 0.45 * sin(progress * .pi))
            let r = min(size.width, size.height) * 0.11
            if (6..<18).contains(hour) {
                ctx.fill(Path(ellipseIn: CGRect(x: x - r * 1.6, y: y - r * 1.6, width: r * 3.2, height: r * 3.2)),
                         with: .color(TZDesign.Illustration.moon.opacity(0.55)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                         with: .color(TZDesign.Illustration.sun))
            } else {
                var moon = Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                let bite = Path(ellipseIn: CGRect(x: x - r * 0.35, y: y - r * 1.15, width: r * 2, height: r * 2))
                moon = moon.subtracting(bite)
                ctx.fill(moon, with: .color(TZDesign.Illustration.moon))
            }

            // Hills
            let hillBack = TZDesign.Illustration.mint.opacity(phase.isDark ? 0.35 : 0.9)
            let hillFront = TZDesign.Illustration.work.opacity(phase.isDark ? 0.35 : 0.55)
            var back = Path()
            back.move(to: CGPoint(x: 0, y: size.height * 0.8))
            back.addQuadCurve(to: CGPoint(x: size.width * 0.6, y: size.height * 0.78),
                              control: CGPoint(x: size.width * 0.3, y: size.height * 0.6))
            back.addQuadCurve(to: CGPoint(x: size.width, y: size.height * 0.74),
                              control: CGPoint(x: size.width * 0.85, y: size.height * 0.64))
            back.addLine(to: CGPoint(x: size.width, y: size.height))
            back.addLine(to: CGPoint(x: 0, y: size.height))
            back.closeSubpath()
            ctx.fill(back, with: .color(hillBack))

            var front = Path()
            front.move(to: CGPoint(x: 0, y: size.height * 0.92))
            front.addQuadCurve(to: CGPoint(x: size.width, y: size.height * 0.9),
                               control: CGPoint(x: size.width * 0.55, y: size.height * 0.74))
            front.addLine(to: CGPoint(x: size.width, y: size.height))
            front.addLine(to: CGPoint(x: 0, y: size.height))
            front.closeSubpath()
            ctx.fill(front, with: .color(hillFront))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - 24h ruler

/// One person's local day as a bar: night, dawn/dusk, day, the working hours band,
/// and a marker at their current time. Lets you compare people at a glance.
struct TZDayRuler: View {
    let date: Date
    let timeZone: TimeZone
    let workStart: Int
    let workEnd: Int
    var height: CGFloat = 10

    var body: some View {
        Canvas { ctx, size in
            let hour = Self.localHour(date: date, timeZone: timeZone)
            let barRect = CGRect(x: 0, y: 0, width: size.width, height: height)
            let bar = Path(roundedRect: barRect, cornerRadius: height / 2)

            ctx.drawLayer { layer in
                layer.clip(to: bar)
                // Night is the base; dawn/day/dusk are painted on top as whole spans (no seams).
                layer.fill(Path(barRect), with: .color(TZDesign.Illustration.night.opacity(0.8)))
                let spans: [(Double, Double, Color)] = [
                    (6, 20, TZDesign.Illustration.dusk),
                    (8, 18, TZDesign.Illustration.dayBand)
                ]
                for span in spans {
                    let x0 = size.width * CGFloat(span.0 / 24)
                    let x1 = size.width * CGFloat(span.1 / 24)
                    layer.fill(Path(CGRect(x: x0, y: 0, width: x1 - x0, height: height)), with: .color(span.2))
                }
            }

            // Work band under the bar
            let workY = height + 3
            for range in Self.workRanges(start: workStart, end: workEnd) {
                let x0 = size.width * CGFloat(range.lowerBound) / 24
                let x1 = size.width * CGFloat(range.upperBound) / 24
                ctx.fill(Path(roundedRect: CGRect(x: x0, y: workY, width: max(2, x1 - x0), height: 3), cornerRadius: 1.5),
                         with: .color(TZDesign.Illustration.work))
            }

            // Now marker
            let mx = size.width * CGFloat(hour / 24)
            let marker = Path(roundedRect: CGRect(x: mx - 2, y: -3, width: 4, height: height + 6), cornerRadius: 2)
            ctx.fill(marker, with: .color(TZDesign.Colors.label))
            ctx.stroke(marker, with: .color(TZDesign.Colors.surface), lineWidth: 1)
        }
        .frame(height: height + 6)
        .accessibilityHidden(true)
    }

    static func localHour(date: Date, timeZone: TimeZone) -> Double {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.hour, .minute], from: date)
        return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60
    }

    /// Working hours as ranges on 0...24 (overnight shifts split in two).
    static func workRanges(start: Int, end: Int) -> [ClosedRange<Int>] {
        if start == end { return [] }
        if start < end { return [start...end] }
        return [start...24, 0...end]
    }
}

// MARK: - Empty state artwork

/// Back cards in the four tints with flags, and the mascot in front.
struct TZEmptyWorldArtwork: View {
    var body: some View {
        ZStack {
            card(TZDesign.Illustration.lavender, flag: "🇯🇵", angle: -14, x: -58, y: 6)
            card(TZDesign.Illustration.peach, flag: "🇬🇧", angle: 12, x: 58, y: 4)
            card(TZDesign.Illustration.mint, flag: "🇧🇷", angle: -4, x: -22, y: -14)
            card(TZDesign.Illustration.butter, flag: "🇺🇸", angle: 6, x: 24, y: -16)
            TZMascot(mood: .greeting, size: 96)
                .offset(y: 26)
        }
        .frame(height: 150)
        .accessibilityHidden(true)
    }

    private func card(_ tint: Color, flag: String, angle: Double, x: CGFloat, y: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: TZDesign.Radius.tile, style: .continuous)
            .fill(tint)
            .frame(width: 64, height: 80)
            .overlay(alignment: .top) {
                Text(flag).font(.system(size: 22)).padding(.top, 8)
            }
            .rotationEffect(.degrees(angle))
            .offset(x: x, y: y)
    }
}
