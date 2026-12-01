//
//  CommonConstant.swift
//  Tokhand
//
//  Created by DOYEON LEE on 5/8/24.
//

import SwiftUI

let PAGE_PADDING: CGFloat = 20

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        return .system(size: size, weight: weight, design: .rounded)
    }
}

struct CapsuleButtonStyle: ButtonStyle {
    var foreground: Color = .white
    var background: Color = .strongCoffee

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(17, .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 24)
            .frame(height: 52)
            .background(background, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
