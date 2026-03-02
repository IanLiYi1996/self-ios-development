import SwiftUI
import CoreData

struct InputView: View {
    @Bindable var viewModel: RecipeViewModel
    @State private var navigateToResult = false
    @State private var showError = false

    /// 快捷食材标签
    private let quickIngredients = ["鸡蛋", "番茄", "土豆", "青椒", "豆腐", "洋葱", "胡萝卜", "白菜"]

    var body: some View {
        VStack(spacing: 20) {
            // Mock 模式提示
            if viewModel.isMockMode {
                HStack {
                    Image(systemName: "info.circle")
                    Text("演示模式 — 请在设置中配置 API Key 以使用真实 AI")
                        .font(.caption)
                }
                .foregroundStyle(.orange)
                .padding(.horizontal)
                .padding(.top, 4)
            }

            // 文本输入
            HStack {
                TextField("输入食材名称...", text: $viewModel.ingredientInput)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { viewModel.addIngredient() }

                Button("添加") { viewModel.addIngredient() }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .disabled(viewModel.ingredientInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal)

            // 快捷标签
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(quickIngredients, id: \.self) { name in
                        Button(name) { viewModel.addIngredient(name) }
                            .buttonStyle(.bordered)
                            .tint(viewModel.selectedIngredients.contains(name) ? .orange : .gray)
                            .disabled(viewModel.selectedIngredients.contains(name))
                    }
                }
                .padding(.horizontal)
            }

            // 已选食材
            if !viewModel.selectedIngredients.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("已选食材")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    FlowLayout(spacing: 8) {
                        ForEach(viewModel.selectedIngredients, id: \.self) { name in
                            IngredientTag(name: name) {
                                viewModel.removeIngredient(name)
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }

            Spacer()

            // 生成按钮
            Button {
                Task {
                    await viewModel.generateRecipe()
                    if viewModel.generatedRecipe != nil {
                        navigateToResult = true
                    } else if viewModel.errorMessage != nil {
                        showError = true
                    }
                }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                } else {
                    Text("生成食谱")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .disabled(viewModel.selectedIngredients.isEmpty || viewModel.isLoading)
            .padding(.horizontal)
            .padding(.bottom)
        }
        .navigationTitle("选择食材")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $navigateToResult) {
            if let recipe = viewModel.generatedRecipe {
                ResultView(recipe: recipe)
            }
        }
        .alert("生成失败", isPresented: $showError) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "未知错误")
        }
    }
}

// MARK: - Ingredient Tag

private struct IngredientTag: View {
    let name: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(name)
                .font(.subheadline)
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.orange.opacity(0.15), in: Capsule())
        .foregroundStyle(.orange)
    }
}

// MARK: - Flow Layout (Tag Wrapping)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(in: proposal.width ?? 0, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: ProposedViewSize(subviews[index].sizeThatFits(.unspecified))
            )
        }
    }

    private func layout(in maxWidth: CGFloat, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}

#Preview {
    NavigationStack {
        InputView(viewModel: RecipeViewModel(context: PersistenceController.preview.container.viewContext))
    }
}
