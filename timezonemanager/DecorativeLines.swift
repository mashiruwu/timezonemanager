//
//  DecorativeLines.swift
//  timezonemanager
//
//  Created by Diego Henrick on 01/03/26.
//

import SwiftUI
import Combine

struct DecorativeLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        // Wavy horizontal lines
        let lines = 4
        for i in 0..<lines {
            let y = rect.height * (0.22 + 0.16 * CGFloat(i))
            path.move(to: CGPoint(x: 0, y: y))
            path.addCurve(to: CGPoint(x: rect.width, y: y),
                          control1: CGPoint(x: rect.width * 0.25, y: y - 24),
                          control2: CGPoint(x: rect.width * 0.75, y: y + 24))
        }

        // Light diagonal curve
        path.move(to: CGPoint(x: rect.width * 0.65, y: 0))
        path.addCurve(to: CGPoint(x: rect.width * 1.1, y: rect.height * 0.9),
                      control1: CGPoint(x: rect.width * 0.85, y: rect.height * 0.15),
                      control2: CGPoint(x: rect.width * 1.05, y: rect.height * 0.55))

        return path
    }
}
