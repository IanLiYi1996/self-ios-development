import Foundation

// MARK: - AI Service Protocol

protocol AIServiceProtocol {
    func generateRecipe(from ingredients: [String]) async throws -> RecipeData
}

// MARK: - Mock Implementation

struct MockAIService: AIServiceProtocol {
    func generateRecipe(from ingredients: [String]) async throws -> RecipeData {
        // 模拟网络延迟
        try await Task.sleep(for: .seconds(1.5))

        return RecipeData(
            title: "快手\(ingredients.first ?? "美味")小炒",
            ingredients: ingredients.map { IngredientItem(name: $0, amount: "适量") } +
                [IngredientItem(name: "盐", amount: "少许"),
                 IngredientItem(name: "食用油", amount: "适量")],
            steps: [
                "将所有食材洗净，切成适当大小的块状",
                "热锅倒入适量食用油，油热后先放入不易熟的食材翻炒",
                "待食材变色后加入剩余食材，大火翻炒均匀",
                "加入盐等调味料，翻炒至所有食材熟透",
                "出锅装盘，即可享用"
            ]
        )
    }
}
