//
//  RecipeRowView.swift
//  Tokhand
//
//  Created by DOYEON LEE on 5/6/24.
//

import SwiftUI

struct RecipeRowView: View {
    let recipe: Recipe
    let isSelected: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isDeleteAlertPresented = false

    private var sortedSteps: [Step] {
        return recipe.steps.sorted(by: { $0.order < $1.order })
    }

    var body: some View {
        let lastStep = sortedSteps.last ?? Step()

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? Color.coffee : Color.strongCoffee.opacity(0.25))
                Text(recipe.name.isEmpty ? "이름 없는 레시피" : recipe.name)
                    .font(.rounded(17, .semibold))
                    .lineLimit(1)
                if recipe.author == .admin {
                    Text(recipe.author.description)
                        .font(.rounded(12, .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.coffee.opacity(0.12), in: Capsule())
                }
                Spacer()
                if recipe.author != .admin {
                    Menu {
                        menuItems
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 44, height: 32)
                    }
                    .accessibilityLabel("레시피 관리")
                }
            }

            Text("\(sortedSteps.count)단계 · "
                 + "\(TimeFormatHelper.secondsToTimeString(lastStep.accumulatedSeconds ?? 0)) · "
                 + "\(lastStep.accumulatedWater ?? 0)ml")
                .font(.rounded(14, .medium))
                .foregroundStyle(Color.strongCoffee.opacity(0.6))

            StepRatioBar(steps: sortedSteps)
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(isSelected ? Color.coffee : .clear, lineWidth: 2)
        }
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .onTapGesture(perform: onSelect)
        .contextMenu {
            if recipe.author != .admin {
                menuItems
            }
        }
        .alert("레시피를 삭제할까요?", isPresented: $isDeleteAlertPresented) {
            Button("삭제", role: .destructive, action: onDelete)
            Button("취소", role: .cancel) {}
        } message: {
            Text("삭제한 레시피는 되돌릴 수 없습니다.")
        }
    }

    @ViewBuilder
    private var menuItems: some View {
        Button(action: onEdit) {
            Label("수정", systemImage: "pencil")
        }
        Button(role: .destructive, action: { isDeleteAlertPresented = true }) {
            Label("삭제", systemImage: "trash")
        }
    }
}

/// 단계별 추출 시간을 비율 막대로, 각 단계의 물 양을 그 아래에 표시한다.
private struct StepRatioBar: View {
    let steps: [Step]

    var body: some View {
        let totalSeconds = max(steps.reduce(0) { $0 + $1.seconds }, 1)

        GeometryReader { proxy in
            let spacing: CGFloat = 4
            let availableWidth = proxy.size.width - spacing * CGFloat(max(steps.count - 1, 0))

            HStack(alignment: .top, spacing: spacing) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                    VStack(alignment: .leading, spacing: 6) {
                        Capsule()
                            .fill(Color.coffee.opacity(0.35 + 0.65 * Double(index + 1) / Double(steps.count)))
                            .frame(height: 6)
                        Text("\(step.seconds)초")
                            .font(.rounded(12, .semibold))
                        Text("\(step.water)ml")
                            .font(.rounded(12))
                            .opacity(0.6)
                    }
                    .lineLimit(1)
                    .frame(
                        width: availableWidth * CGFloat(step.seconds) / CGFloat(totalSeconds),
                        alignment: .leading
                    )
                }
            }
        }
        .frame(height: 44)
        .foregroundStyle(Color.strongCoffee)
    }
}

#Preview {
    RecipeRowView(recipe: sampleRecipe, isSelected: true, onSelect: {}, onEdit: {}, onDelete: {})
        .padding()
        .background(Color.cream)
}
