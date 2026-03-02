import Foundation
import CoreData
import Observation

@Observable
class RecipeViewModel {

    // MARK: - Input State

    var ingredientInput: String = ""
    var selectedIngredients: [String] = []

    // MARK: - Generation State

    var isLoading = false
    var generatedRecipe: RecipeData?
    var errorMessage: String?

    // MARK: - Dependencies

    private let viewContext: NSManagedObjectContext
    private let config: APIConfig

    /// 根据 API 配置自动选择真实服务或 Mock
    private var aiService: AIServiceProtocol {
        if config.isConfigured {
            return NetworkAIService(config: config)
        }
        return MockAIService()
    }

    /// 当前是否使用 Mock 数据
    var isMockMode: Bool { !config.isConfigured }

    init(context: NSManagedObjectContext, config: APIConfig = .shared) {
        self.viewContext = context
        self.config = config
    }

    // MARK: - Ingredient Management

    func addIngredient() {
        let trimmed = ingredientInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !selectedIngredients.contains(trimmed) else { return }
        selectedIngredients.append(trimmed)
        ingredientInput = ""
    }

    func addIngredient(_ name: String) {
        guard !selectedIngredients.contains(name) else { return }
        selectedIngredients.append(name)
    }

    func removeIngredient(_ name: String) {
        selectedIngredients.removeAll { $0 == name }
    }

    // MARK: - Recipe Generation

    func generateRecipe() async {
        guard !selectedIngredients.isEmpty else { return }

        isLoading = true
        errorMessage = nil
        generatedRecipe = nil

        do {
            let recipe = try await aiService.generateRecipe(from: selectedIngredients)
            generatedRecipe = recipe
            saveRecipe(recipe)
        } catch {
            errorMessage = "生成失败，请重试: \(error.localizedDescription)"
        }

        isLoading = false
    }

    // MARK: - Core Data

    private func saveRecipe(_ data: RecipeData) {
        let recipe = Recipe(context: viewContext)
        recipe.id = UUID()
        recipe.title = data.title
        recipe.createdAt = Date()
        recipe.rawIngredients = selectedIngredients.joined(separator: ", ")

        if let ingredientsJSON = try? JSONEncoder().encode(data.ingredients) {
            recipe.ingredients = String(data: ingredientsJSON, encoding: .utf8)
        }
        if let stepsJSON = try? JSONEncoder().encode(data.steps) {
            recipe.steps = String(data: stepsJSON, encoding: .utf8)
        }

        do {
            try viewContext.save()
        } catch {
            print("Failed to save recipe: \(error)")
        }
    }

    func deleteRecipe(_ recipe: Recipe) {
        viewContext.delete(recipe)
        try? viewContext.save()
    }

    func recipeData(from recipe: Recipe) -> RecipeData? {
        guard let title = recipe.title else { return nil }

        let ingredients: [IngredientItem] = {
            guard let json = recipe.ingredients?.data(using: .utf8),
                  let items = try? JSONDecoder().decode([IngredientItem].self, from: json)
            else { return [] }
            return items
        }()

        let steps: [String] = {
            guard let json = recipe.steps?.data(using: .utf8),
                  let items = try? JSONDecoder().decode([String].self, from: json)
            else { return [] }
            return items
        }()

        return RecipeData(title: title, ingredients: ingredients, steps: steps)
    }

    func resetInput() {
        selectedIngredients = []
        ingredientInput = ""
        generatedRecipe = nil
        errorMessage = nil
    }
}
