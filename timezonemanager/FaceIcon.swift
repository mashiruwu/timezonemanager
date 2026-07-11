//
//  FaceIcon.swift
//  timezonemanager
//
//  Created by Diego Henrick on 01/03/26.
//

import SwiftUI
import Combine

enum Mood {
    case smile
    case neutral
    case sad
}

struct FaceIcon: View {
    let mood: Mood

    private var color: Color {
        switch mood {
        case .smile: return .green
        case .neutral: return .orange
        case .sad: return .red
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let lw = max(1, min(w, h) * 0.12)
            let eyeSize = max(1.5, min(w, h) * 0.14)
            let eyeOffsetX = w * 0.22
            let eyeY = h * 0.35

            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                Circle()
                    .stroke(color, lineWidth: lw)

                Circle()
                    .fill(color)
                    .frame(width: eyeSize, height: eyeSize)
                    .position(x: w * 0.5 - eyeOffsetX, y: eyeY)
                Circle()
                    .fill(color)
                    .frame(width: eyeSize, height: eyeSize)
                    .position(x: w * 0.5 + eyeOffsetX, y: eyeY)

                Path { path in
                    let mouthWidth = w * 0.44
                    let mouthHeight = h * 0.22
                    let center = CGPoint(x: w * 0.5, y: h * 0.68)
                    let left = CGPoint(x: center.x - mouthWidth / 2, y: center.y)
                    let right = CGPoint(x: center.x + mouthWidth / 2, y: center.y)

                    path.move(to: left)
                    switch mood {
                    case .smile:
                        path.addCurve(to: right,
                                      control1: CGPoint(x: center.x - mouthWidth * 0.25, y: center.y + mouthHeight),
                                      control2: CGPoint(x: center.x + mouthWidth * 0.25, y: center.y + mouthHeight))
                    case .neutral:
                        path.addLine(to: right)
                    case .sad:
                        path.addCurve(to: right,
                                      control1: CGPoint(x: center.x - mouthWidth * 0.25, y: center.y - mouthHeight),
                                      control2: CGPoint(x: center.x + mouthWidth * 0.25, y: center.y - mouthHeight))
                    }
                }
                .stroke(color, lineWidth: lw)
            }
        }
    }
}
