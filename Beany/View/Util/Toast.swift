//
//  Toast.swift
//  Beany
//
//  Created by DOYEON LEE on 12/1/26.
//

import SwiftUI

private struct ToastModifier: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let message {
                    Label(message, systemImage: "exclamationmark.circle.fill")
                        .font(.rounded(15, .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(Color.strongCoffee.opacity(0.92), in: Capsule())
                        .padding(.horizontal, PAGE_PADDING)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .onTapGesture { self.message = nil }
                        // 같은 메시지가 다시 들어와도 id가 바뀌어 타이머가 처음부터 다시 돈다
                        .task(id: message) {
                            UINotificationFeedbackGenerator().notificationOccurred(.warning)
                            try? await Task.sleep(for: .seconds(2))
                            guard !Task.isCancelled else { return }
                            withAnimation { self.message = nil }
                        }
                }
            }
            .animation(.spring(duration: 0.3), value: message)
    }
}

extension View {
    func toast(message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}
