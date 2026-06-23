//
//  ConfettiView.swift
//  DiscoverCanadaPrep
//
//  A lightweight, one-shot celebration overlay (no dependencies).
//

import SwiftUI

struct ConfettiView: View {
    private let count = 22
    @State private var animate = false

    private let symbols = ["leaf.fill", "star.fill", "sparkle", "circle.fill"]
    private let colors: [Color] = [DCColor.brandRed, .yellow, .orange, DCColor.correct]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<count, id: \.self) { i in
                    Image(systemName: symbols[i % symbols.count])
                        .font(.system(size: CGFloat(12 + (i * 7) % 16)))
                        .foregroundStyle(colors[i % colors.count])
                        .position(x: CGFloat((i * 53) % max(1, Int(geo.size.width))),
                                  y: animate ? geo.size.height + 60 : -60)
                        .rotationEffect(.degrees(animate ? Double((i * 97) % 360) : 0))
                        .opacity(animate ? 0 : 1)
                        .animation(.easeIn(duration: 1.7 + Double(i % 5) * 0.2), value: animate)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { animate = true }
    }
}
