import Foundation

/// AI 返回的单个食材
struct IngredientItem: Codable, Identifiable {
    var id: String { name }
    let name: String
    let amount: String
}

/// AI 返回的完整食谱数据
struct RecipeData: Codable {
    let title: String
    let ingredients: [IngredientItem]
    let steps: [String]
}
