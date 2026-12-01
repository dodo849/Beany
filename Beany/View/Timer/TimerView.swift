//
//  TimerView.swift
//  Tokhand
//
//  Created by DOYEON LEE on 5/5/24.
//

import SwiftUI

import ComposableArchitecture
import StackCoordinator

struct TimerView: View {
    private let screenHeight = UIScreen.main.bounds.size.height

    var coordinator: BaseCoordinator<TimerLink>

    @Bindable var store: StoreOf<TimerReducer>

    private var currentWater: CGFloat {
        // 레시피 로드 전 빈 Step은 seconds가 0이라 0으로 나누지 않도록 막는다
        guard store.currentStep.seconds > 0 else { return 0 }
        let currentWaterSpeed = CGFloat(store.currentStep.water) / CGFloat(store.currentStep.seconds)
        let currentSecondElapsed = CGFloat(store.secondsElapsed + store.currentStep.seconds
                                           - (store.currentStep.accumulatedSeconds ?? 0))
        let previousAccumulatedWater = CGFloat(store.currentStep.accumulatedWater ?? 0)
        - CGFloat(store.currentStep.water)
        return currentWaterSpeed * currentSecondElapsed + previousAccumulatedWater
    }
    private var waterRatio: CGFloat {
        return min(max(currentWater / CGFloat(max(store.totalWater, 1)), 0), 1)
    }
    private var sortedSteps: [Step] {
        return store.recipe.steps.sorted(by: { $0.order < $1.order })
    }

    var body: some View {
        ZStack {
            ZStack {
                Color.cream
                WaveView(waveOffset: store.secondsElapsed)
                    .position(
                        x: UIScreen.main.bounds.size.width / 2,
                        y: screenHeight * 1.5 - screenHeight * waterRatio
                    )
                    .animation(.linear(duration: 1), value: store.secondsElapsed)
                MeasurementView(max: store.totalWater)
                    .opacity(store.timerState == .ready ? 0 : 1)
            }
            .ignoresSafeArea()

            GeometryReader { proxy in
                ZStack {
                    content(inverted: false)
                    // 물에 잠긴 영역만 흰색 레이어를 보여줘 글자색이 수면 기준으로 바뀌게 한다
                    content(inverted: true)
                        .allowsHitTesting(false)
                        .mask(alignment: .bottom) {
                            Rectangle()
                                .frame(height: max(0, screenHeight * waterRatio
                                                   - proxy.safeAreaInsets.bottom))
                                .animation(.linear(duration: 1), value: store.secondsElapsed)
                        }
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if store.timerState != .complete {
                store.send(.startTimer)
            }
        }
        .onAppear {
            store.send(.onAppear)
        }
        .onChange(of: store.timerState) {
            UIApplication.shared.isIdleTimerDisabled = store.timerState == .active
        }
        .animation(.easeInOut(duration: 0.25), value: store.timerState)
    }

    @ViewBuilder
    private func content(inverted: Bool) -> some View {
        let primary: Color = inverted ? .white : .strongCoffee

        VStack(spacing: 0) {
            topBar(primary: primary)
            header(primary: primary)
                .padding(.top, 8)
            Spacer()
            clock(primary: primary)
            Spacer()
            bottom(inverted: inverted)
                .padding(.bottom, 24)
        }
        .padding(.horizontal, PAGE_PADDING)
        .foregroundStyle(primary)
    }

    private func topBar(primary: Color) -> some View {
        HStack(spacing: 4) {
            Spacer()
            if store.timerState != .active {
                iconButton("cup.and.saucer", label: "레시피") { coordinator.push(.recipeView) }
                iconButton("gearshape", label: "설정") { coordinator.push(.settingView) }
            }
        }
        .frame(height: 44)
    }

    private func iconButton(_ systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20, weight: .regular))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func header(primary: Color) -> some View {
        switch store.timerState {
        case .ready:
            VStack(spacing: 6) {
                Text(store.recipe.name.isEmpty ? "이름 없는 레시피" : store.recipe.name)
                    .font(.rounded(26, .bold))
                Text("\(sortedSteps.count)단계 · \(TimeFormatHelper.secondsToTimeString(store.totalSeconds))"
                     + " · \(store.totalWater)ml")
                    .font(.rounded(15, .medium))
                    .opacity(0.6)
            }
        case .active, .paused:
            VStack(spacing: 8) {
                Text("\(store.currentStep.order + 1) / \(sortedSteps.count) 단계")
                    .font(.rounded(13, .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .overlay(Capsule().stroke(primary.opacity(0.4)))
                Text(store.currentStep.name.isEmpty ? "추출" : store.currentStep.name)
                    .font(.rounded(26, .bold))
                if !store.currentStep.helpText.isEmpty {
                    Text(store.currentStep.helpText)
                        .font(.rounded(16))
                        .multilineTextAlignment(.center)
                        .opacity(0.75)
                }
            }
        case .complete:
            VStack(spacing: 6) {
                Text("추출 완료")
                    .font(.rounded(26, .bold))
                Text("맛있게 드세요")
                    .font(.rounded(16))
                    .opacity(0.75)
            }
        }
    }

    @ViewBuilder
    private func clock(primary: Color) -> some View {
        VStack(spacing: 10) {
            Text(TimeFormatHelper.secondsToClockString(store.secondsElapsed))
                .font(.rounded(80, .bold))
                .monospacedDigit()
                .contentTransition(.numericText())

            switch store.timerState {
            case .ready:
                TimerStepListView(steps: sortedSteps, primary: primary)
                    .padding(.top, 16)
            case .active, .paused:
                let remaining = (store.currentStep.accumulatedSeconds ?? 0) - store.secondsElapsed
                HStack(spacing: 16) {
                    Label("\(store.currentStep.accumulatedWater ?? 0)ml까지", systemImage: "drop.fill")
                    Label("\(remaining)초 남음", systemImage: "clock.fill")
                }
                .font(.rounded(17, .semibold))
                .monospacedDigit()
            case .complete:
                Label("총 \(store.totalWater)ml", systemImage: "drop.fill")
                    .font(.rounded(17, .semibold))
            }
        }
    }

    @ViewBuilder
    private func bottom(inverted: Bool) -> some View {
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

#Preview {
    NavigationStack {
        TimerView(
            coordinator: BaseCoordinator<TimerLink>(),
            store: Store(initialState: TimerReducer.State()) {
                TimerReducer()
            }
        )
    }
}
