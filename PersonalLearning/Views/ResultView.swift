import SwiftUI

struct ResultView: View {
    let recipe: RecipeData

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // 菜名标题
                Text(recipe.title)
                    .font(.largeTitle.bold())
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top)

                // 食材清单
                VStack(alignment: .leading, spacing: 12) {
                    Label("食材清单", systemImage: "basket.fill")
                        .font(.title3.bold())
                        .foregroundStyle(.orange)

                    ForEach(recipe.ingredients) { item in
                        HStack {
                            Text(item.name)
                            Spacer()
                            Text(item.amount)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                        Divider()
                    }
                }
                .padding(.horizontal)

                // 制作步骤
                VStack(alignment: .leading, spacing: 12) {
                    Label("制作步骤", systemImage: "list.number")
                        .font(.title3.bold())
                        .foregroundStyle(.orange)

                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(.orange, in: Circle())

                            Text(step)
                                .font(.body)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 32)
        }
        .navigationTitle("食谱详情")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        ResultView(recipe: RecipeData(
            title: "番茄炒蛋",
            ingredients: [
                IngredientItem(name: "番茄", amount: "2个"),
                IngredientItem(name: "鸡蛋", amount: "3个"),
                IngredientItem(name: "盐", amount: "适量")
            ],
            steps: [
                "番茄洗净切块",
                "鸡蛋打散加少许盐搅匀",
                "热锅凉油，倒入蛋液炒至凝固盛出",
                "锅中加油，放入番茄翻炒出汁",
                "加入炒好的鸡蛋，调味翻炒均匀即可"
            ]
        ))
    }
}
