//
//  RecipeView.swift
//  Tokhand
//
//  Created by DOYEON LEE on 5/6/24.
//

import SwiftUI
import SwiftData

import StackCoordinator

struct RecipeView: View {

    var coordinator: BaseCoordinator<RecipeLink> = BaseCoordinator<RecipeLink>()

    @Environment(\.modelContext) private var context
    @Query(sort: \Recipe.createdAt)
    private var recipes: [Recipe]
    @AppStorage(UserDefaultsKey.selectedRecipeId.rawValue)
    private var selectedRecipeId: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(recipes) { recipe in
                    RecipeRowView(
                        recipe: recipe,
                        isSelected: selectedRecipeId == recipe.id.uuidString,
                        onSelect: { select(recipe) },
                        onEdit: { coordinator.push(.recipeAddView(recipe)) },
                        onDelete: { delete(recipe) }
                    )
                }

                if !recipes.contains(where: { $0.author == .user }) {
                    addRecipeHint
                }

                if let loadedAd = NativeAdStore.recipeList.loadedAd {
                    let cardWidth = UIScreen.main.bounds.width - PAGE_PADDING * 2
                    NativeAdMediaCard(nativeAd: loadedAd)
                        .frame(height: NativeAdMediaCard.height(forWidth: cardWidth))
                }
            }
            .padding(PAGE_PADDING)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(Color.strongCoffee)
        .background(Color.cream)
        .navigationTitle("레시피")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { coordinator.push(.recipeAddView()) }) {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.strongCoffee)
                }
                .accessibilityLabel("레시피 추가")
            }
        }
        .customBackButton {
            coordinator.path.removeLast()
        }
        .task(id: AdConsent.shared.canShowAds) {
            NativeAdStore.recipeList.load()
        }
    }

    private var addRecipeHint: some View {
        Button(action: { coordinator.push(.recipeAddView()) }) {
            VStack(spacing: 8) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 24))
                Text("나만의 레시피 추가하기")
                    .font(.rounded(15, .semibold))
                Text("원두와 드리퍼에 맞춰 단계별 시간과 물 양을 정해보세요")
                    .font(.rounded(13))
                    .multilineTextAlignment(.center)
                    .opacity(0.6)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.strongCoffee.opacity(0.2), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
            }
        }
        .foregroundStyle(Color.strongCoffee)
    }

    private func select(_ recipe: Recipe) {
        selectedRecipeId = recipe.id.uuidString
        coordinator.path.removeLast()
    }

    private func delete(_ recipe: Recipe) {
        if selectedRecipeId == recipe.id.uuidString,
           let defaultRecipe = recipes.first(where: { $0.author == .admin }) {
            selectedRecipeId = defaultRecipe.id.uuidString
        }
        context.delete(recipe)
    }
}

#Preview {
    RecipeView(coordinator: BaseCoordinator<RecipeLink>())
}
