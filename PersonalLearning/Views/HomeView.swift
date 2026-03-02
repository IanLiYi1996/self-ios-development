import SwiftUI
import CoreData

struct HomeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var viewModel: RecipeViewModel

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Recipe.createdAt, ascending: false)],
        animation: .default
    )
    private var recipes: FetchedResults<Recipe>

    @State private var showInput = false
    @State private var showSettings = false
    @State private var selectedRecipe: Recipe?

    init(context: NSManagedObjectContext) {
        _viewModel = State(wrappedValue: RecipeViewModel(context: context))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 开始烹饪按钮
                Button {
                    viewModel.resetInput()
                    showInput = true
                } label: {
                    Label("开始烹饪", systemImage: "flame.fill")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.orange.gradient, in: RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal)
                .padding(.top)

                // 历史记录
                if recipes.isEmpty {
                    ContentUnavailableView(
                        "还没有食谱",
                        systemImage: "fork.knife",
                        description: Text("点击「开始烹饪」，用冰箱里的食材生成一道菜吧！")
                    )
                } else {
                    List {
                        ForEach(recipes) { recipe in
                            RecipeCard(recipe: recipe)
                                .contentShape(Rectangle())
                                .onTapGesture { selectedRecipe = recipe }
                        }
                        .onDelete(perform: deleteRecipes)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("冰箱大厨")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .navigationDestination(isPresented: $showSettings) {
                SettingsView()
            }
            .navigationDestination(isPresented: $showInput) {
                InputView(viewModel: viewModel)
            }
            .navigationDestination(item: $selectedRecipe) { recipe in
                if let data = viewModel.recipeData(from: recipe) {
                    ResultView(recipe: data)
                }
            }
        }
    }

    private func deleteRecipes(offsets: IndexSet) {
        withAnimation {
            offsets.map { recipes[$0] }.forEach(viewModel.deleteRecipe)
        }
    }
}

// MARK: - Recipe Card

private struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.title ?? "未命名食谱")
                    .font(.headline)
                Text(recipe.rawIngredients ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if let date = recipe.createdAt {
                Text(date, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    HomeView(context: PersistenceController.preview.container.viewContext)
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
