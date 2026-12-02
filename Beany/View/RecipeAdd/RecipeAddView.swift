//
//  RecipeAddView.swift
//  Tokhand
//
//  Created by DOYEON LEE on 5/6/24.
//

import SwiftUI
import SwiftData

import ComposableArchitecture
import StackCoordinator

@MainActor
struct RecipeAddView: View {
    struct RecipeInputModel: Equatable {
        var id: UUID?
        var name: String = ""
        var steps: [StepInputModel] = [.init()]
    }
    
    struct StepInputModel: Equatable {
        var name: String = ""
        var seconds: String = "30"
        var water: String = "40"
        var helpText: String = ""
    }

    // MARK: Dependencies
    @Environment(\.modelContext) var context
    var coordinator: BaseCoordinator<RecipeLink> = BaseCoordinator<RecipeLink>()
    
    // MARK: State
    @State var recipe: RecipeInputModel
    @State var toastMessage: String?

    private typealias Limit = RecipeInputModel.Limit
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    sectionTitle("레시피 이름")
                    TextField("예: 에티오피아 라이트 로스팅", text: nameBinding)
                        .font(.rounded(17, .medium))
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        sectionTitle("추출 단계")
                        Spacer()
                        Text("총 \(TimeFormatHelper.secondsToTimeString(totalSeconds)) · \(totalWater)ml")
                            .font(.rounded(14, .medium))
                            .opacity(0.6)
                    }
                    ForEach(recipe.steps.indices, id: \.self) { index in
                        stepCard(index)
                    }
                    Button(action: addStepAtEnd) {
                        Label("단계 추가", systemImage: "plus")
                            .font(.rounded(16, .semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(
                                        Color.strongCoffee.opacity(0.25),
                                        style: StrokeStyle(lineWidth: 1.5, dash: [6])
                                    )
                            }
                    }
                }

                if let loadedAd = NativeAdStore.recipeEdit.loadedAd {
                    NativeAdCard(nativeAd: loadedAd)
                        .frame(height: NativeAdCard.height)
                }
            }
            .padding(PAGE_PADDING)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(Color.strongCoffee)
        .background(Color.cream)
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .addHideKeyboardGuesture()
        .toast(message: $toastMessage)
        .task(id: AdConsent.shared.canShowAds) {
            NativeAdStore.recipeEdit.load()
        }
        .navigationTitle(recipe.id == nil ? "새 레시피" : "레시피 수정")
        .navigationBarTitleDisplayMode(.inline)
        .customBackButton {
            coordinator.path.removeLast()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: saveRecipe) {
                    Text("저장")
                        .font(.rounded(16, .semibold))
                        .foregroundStyle(Color.strongCoffee)
                }
            }
        }
    }

    private var totalSeconds: Int {
        return recipe.steps.reduce(0) { $0 + (Int($1.seconds) ?? 0) }
    }

    private var totalWater: Int {
        return recipe.steps.reduce(0) { $0 + (Int($1.water) ?? 0) }
    }

    private func stepCard(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(index + 1)")
                    .font(.rounded(13, .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.coffee, in: Circle())
                TextField("단계 이름 (예: 뜸들이기)", text: $recipe.steps[index].name)
                    .font(.rounded(17, .semibold))
                if recipe.steps.count > 1 {
                    Button(action: { removeStep(index) }) {
                        Image(systemName: "trash")
                            .font(.system(size: 15))
                            .frame(width: 36, height: 36)
                            .foregroundStyle(Color.strongCoffee.opacity(0.4))
                    }
                    .accessibilityLabel("\(index + 1)단계 삭제")
                }
            }

            HStack(spacing: 10) {
                numberField(
                    "시간", unit: "초", systemImage: "clock",
                    text: numberBinding(index, \.seconds, range: Limit.seconds, label: "시간", unit: "초")
                )
                numberField(
                    "물 양", unit: "ml", systemImage: "drop",
                    text: numberBinding(index, \.water, range: Limit.water, label: "물 양", unit: "ml")
                )
            }

            TextField("추출할 때 참고할 메모 (선택)", text: $recipe.steps[index].helpText, axis: .vertical)
                .font(.rounded(15))
                .padding(12)
                .background(Color.cream, in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
    }

    private var nameBinding: Binding<String> {
        return Binding(
            get: { recipe.name },
            set: { newValue in
                if newValue.count > Limit.maxNameLength {
                    recipe.name = String(newValue.prefix(Limit.maxNameLength))
                    toastMessage = "레시피 이름은 \(Limit.maxNameLength)자까지 입력할 수 있어요"
                } else {
                    recipe.name = newValue
                }
            }
        )
    }

    /// 범위를 벗어난 값은 가장 가까운 한도로 바꾸고 토스트로 알린다.
    /// 최솟값이 1인 이유: 0초 단계가 있으면 타이머의 물 속도 계산이 0으로 나누게 된다.
    /// 빈 값은 입력 중일 수 있어 그대로 두고 저장할 때 검사한다.
    private func numberBinding(
        _ index: Int,
        _ keyPath: WritableKeyPath<StepInputModel, String>,
        range: ClosedRange<Int>,
        label: String,
        unit: String
    ) -> Binding<String> {
        return Binding(
            get: { recipe.steps[index][keyPath: keyPath] },
            set: { newValue in
                let digits = newValue.filter(\.isNumber)
                guard let value = Int(digits) else {
                    recipe.steps[index][keyPath: keyPath] = digits
                    return
                }
                if value < range.lowerBound {
                    recipe.steps[index][keyPath: keyPath] = String(range.lowerBound)
                    toastMessage = "\(label)은 \(range.lowerBound)\(unit)부터 입력할 수 있어요"
                } else if value > range.upperBound {
                    recipe.steps[index][keyPath: keyPath] = String(range.upperBound)
                    toastMessage = "\(label)은 최대 \(range.upperBound)\(unit)까지 입력할 수 있어요"
                } else {
                    recipe.steps[index][keyPath: keyPath] = String(value)
                }
            }
        )
    }

}

private extension RecipeAddView {
    func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.rounded(15, .semibold))
            .opacity(0.7)
    }

    func numberField(
        _ title: String,
        unit: String,
        systemImage: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: systemImage)
                .font(.rounded(12, .medium))
                .opacity(0.6)
            HStack(spacing: 4) {
                TextField("0", text: text)
                    .font(.rounded(20, .semibold))
                    .keyboardType(.numberPad)
                    .monospacedDigit()
                Text(unit)
                    .font(.rounded(15, .medium))
                    .opacity(0.6)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cream, in: RoundedRectangle(cornerRadius: 12))
    }
}
