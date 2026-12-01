//
//  RecipeAddView+Action.swift
//  Beany
//
//  Created by DOYEON LEE on 12/1/26.
//

import SwiftUI
import SwiftData

extension RecipeAddView {
    func addStepAtEnd() {
        guard recipe.steps.count < RecipeInputModel.Limit.maxStepCount else {
            toastMessage = "단계는 최대 \(RecipeInputModel.Limit.maxStepCount)개까지 추가할 수 있어요"
            return
        }
        addStep(recipe.steps.count - 1)
    }

    func addStep(_ index: Int) {
        withAnimation {
            recipe.steps.insert(.init(), at: index + 1)
        }
    }

    func removeStep(_ index: Int) {
        _ = withAnimation {
            recipe.steps.remove(at: index)
        }
    }

    func saveRecipe() {
        if let message = recipe.validationMessage() {
            toastMessage = message
            return
        }
        coordinator.path.removeLast()
        if let recipeId = recipe.id {
            let fetchPredicate = FetchDescriptor<Recipe>(
                predicate: Recipe.findByIdPredicate(recipeId)
            )
            guard let exsistRecipe = try? context.fetch(fetchPredicate).first
            else { return }
            
            exsistRecipe.name = recipe.name
            exsistRecipe.steps.forEach { context.delete($0) }
            exsistRecipe.setSteps(recipe.steps.enumerated()
                .map { index, step in
                    return Step(
                        order: index,
                        name: step.name,
                        helpText: step.helpText,
                        seconds: Int(step.seconds) ?? 1,
                        water: Int(step.water) ?? 1
                    )
                }
            )
            try? context.save()
        } else {
            let newRecipe = Recipe(
                name: recipe.name,
                steps: recipe.steps.enumerated().map { index, step in
                    return Step(
                        order: index,
                        name: step.name,
                        helpText: step.helpText,
                        seconds: Int(step.seconds) ?? 1,
                        water: Int(step.water) ?? 1
                    )
                }
            )
            context.insert(newRecipe)
        }
    }
}
