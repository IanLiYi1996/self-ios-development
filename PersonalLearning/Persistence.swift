import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext

        // 创建预览用的示例食谱
        let sampleRecipe = Recipe(context: viewContext)
        sampleRecipe.id = UUID()
        sampleRecipe.title = "番茄炒蛋"
        sampleRecipe.rawIngredients = "番茄, 鸡蛋"
        sampleRecipe.createdAt = Date()

        let ingredients = [
            IngredientItem(name: "番茄", amount: "2个"),
            IngredientItem(name: "鸡蛋", amount: "3个"),
            IngredientItem(name: "盐", amount: "适量")
        ]
        let steps = ["番茄洗净切块", "鸡蛋打散", "热锅炒蛋", "加入番茄翻炒", "调味出锅"]

        sampleRecipe.ingredients = String(data: try! JSONEncoder().encode(ingredients), encoding: .utf8)
        sampleRecipe.steps = String(data: try! JSONEncoder().encode(steps), encoding: .utf8)

        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "PersonalLearning")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
