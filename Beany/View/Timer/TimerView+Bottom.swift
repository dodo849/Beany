//
//  TimerView+Bottom.swift
//  Beany
//
//  Created by DOYEON LEE on 12/2/26.
//

import SwiftUI

extension TimerView {
    /// 시작 전 화면에만 보이는 광고 자리.
    /// content가 두 번 그려지므로 광고 뷰는 아래 레이어에만 넣고, 흰색 레이어에는 같은 크기의 빈 자리만 둔다.
    @ViewBuilder
    func readyAdSlot(inverted: Bool) -> some View {
        if isReadyAdVisible, let loadedAd = NativeAdStore.timerReady.loadedAd {
            Group {
                if inverted {
                    Color.clear
                } else {
                    NativeAdCard(nativeAd: loadedAd)
                }
            }
            .frame(height: NativeAdCard.height)
            // 화면 아무 곳이나 탭하면 시작되므로, 광고 주변 여백의 탭은 시작으로 처리하지 않고 버린다
            .padding(16)
            .contentShape(Rectangle())
            .onTapGesture {}
            .padding(-16)
            .padding(.bottom, 20)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    @ViewBuilder
    func bottom(inverted: Bool) -> some View {
        let filled = CapsuleButtonStyle(
            foreground: inverted ? .coffee : .white,
            background: inverted ? .white : .strongCoffee
        )
        let outlined = CapsuleButtonStyle(
            foreground: inverted ? .white : .strongCoffee,
            background: (inverted ? Color.white : Color.strongCoffee).opacity(0.12)
        )

        switch store.timerState {
        case .ready:
            Label("화면을 탭하면 시작합니다", systemImage: "hand.tap")
                .font(.rounded(17, .semibold))
                .frame(height: 52)
        case .active:
            Text("화면을 탭하면 일시정지합니다")
                .font(.rounded(14))
                .opacity(0.6)
                .frame(height: 52)
        case .paused:
            HStack(spacing: 12) {
                Button(action: { store.send(.resetTimer) }) {
                    Label("처음부터", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(outlined)
                Button(action: { store.send(.startTimer) }) {
                    Label("계속하기", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(filled)
            }
        case .complete:
            Button(action: { store.send(.resetTimer) }) {
                Label("다시 추출하기", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(filled)
        }
    }
}
