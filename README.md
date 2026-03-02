# FridgeChef (冰箱大厨)

输入冰箱里的剩余食材，AI 帮你生成一道可执行的食谱。

## 功能

- 选择食材（手动输入 + 快捷标签），AI 生成完整食谱
- 食谱包含菜名、食材用量、分步骤说明
- 历史食谱自动保存到本地，随时回看
- 支持 OpenAI、DeepSeek、Claude 等任意 OpenAI 兼容接口
- 未配置 API 时自动使用 Mock 数据，方便开发调试

## 技术栈

| 类别 | 技术 |
|------|------|
| UI | SwiftUI + `@Observable` (iOS 17+) |
| 存储 | Core Data |
| 网络 | URLSession + async/await |
| 架构 | MVVM |
| 并发 | Swift 6 strict concurrency (`MainActor` default isolation) |
| 安全 | API Key 存储在 Keychain |

## 项目结构

```
PersonalLearning/
├── PersonalLearningApp.swift            # App 入口，注入 Core Data 上下文
├── Persistence.swift                    # Core Data 栈配置 + Preview 示例数据
├── ContentView.swift                    # (已弃用，Xcode 模板遗留)
│
├── Models/
│   └── RecipeData.swift                 # AI 返回的食谱数据结构 (Codable)
│
├── ViewModels/
│   └── RecipeViewModel.swift            # 核心业务逻辑：食材管理、AI 调用、Core Data 读写
│
├── Views/
│   ├── HomeView.swift                   # 首页：「开始烹饪」按钮 + 历史食谱列表
│   ├── InputView.swift                  # 输入页：食材输入/选择 + 生成按钮
│   ├── ResultView.swift                 # 结果页：菜名、食材清单、制作步骤
│   └── SettingsView.swift               # 设置页：API 提供商/Key/Model 配置 + 测试连接
│
├── Services/
│   ├── AIService.swift                  # AI 服务协议 + MockAIService
│   ├── NetworkAIService.swift           # 真实 LLM API 调用（OpenAI 兼容格式）
│   └── APIConfig.swift                  # API 配置管理（UserDefaults + Keychain）
│
├── PersonalLearning.xcdatamodeld/       # Core Data 模型：Recipe 实体
└── Assets.xcassets/                     # 图标和颜色资源
```

## 架构说明

```
┌─────────────────────────────────────────────────┐
│                     Views                        │
│  HomeView ─→ InputView ─→ ResultView             │
│       └─→ SettingsView                           │
├─────────────────────────────────────────────────┤
│                  ViewModel                       │
│              RecipeViewModel                     │
│   (食材管理 / AI 调用 / Core Data 读写)            │
├─────────────────────────────────────────────────┤
│                  Services                        │
│  AIServiceProtocol                               │
│    ├── MockAIService      (开发/演示)             │
│    └── NetworkAIService   (真实 API)              │
│  APIConfig  (配置管理)                            │
├─────────────────────────────────────────────────┤
│                   Model                          │
│  RecipeData (Swift struct)  ←→  Recipe (Core Data)│
└─────────────────────────────────────────────────┘
```

**数据流：**

1. 用户在 `InputView` 选择食材
2. `RecipeViewModel` 调用 `AIServiceProtocol.generateRecipe()`
3. 根据 `APIConfig.isConfigured` 自动选择 Mock 或真实服务
4. AI 返回 `RecipeData` → 保存为 Core Data `Recipe` 实体
5. `HomeView` 通过 `@FetchRequest` 自动刷新历史列表

## 快速开始

1. 用 Xcode 打开 `PersonalLearning.xcodeproj`
2. 选择模拟器，Cmd+R 运行
3. 直接体验 Mock 模式，或在设置中配置 API：
   - **OpenAI**: Base URL `https://api.openai.com/v1`，Model `gpt-4o-mini`
   - **DeepSeek**: Base URL `https://api.deepseek.com/v1`，Model `deepseek-chat`
   - **自定义**: 任意 OpenAI 兼容接口

## 环境要求

- Xcode 16+
- iOS 17.0+
- Swift 5.9+
