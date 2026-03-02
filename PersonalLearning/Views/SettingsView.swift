import SwiftUI

struct SettingsView: View {
    @Bindable var config: APIConfig = .shared
    @State private var apiKeyInput: String = ""
    @State private var showKey = false
    @State private var saved = false

    // Test connection state
    @State private var isTesting = false
    @State private var testResult: TestResult?

    enum TestResult {
        case success(String)
        case failure(String)
    }

    var body: some View {
        Form {
            // 提供商选择
            Section("API 提供商") {
                Picker("选择提供商", selection: $config.provider) {
                    ForEach(APIConfig.Provider.allCases) { provider in
                        Text(provider.rawValue).tag(provider)
                    }
                }
                .pickerStyle(.segmented)
            }

            // API Key
            Section {
                HStack {
                    if showKey {
                        TextField("输入 API Key", text: $apiKeyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("输入 API Key", text: $apiKeyInput)
                            .textInputAutocapitalization(.never)
                    }
                    Button {
                        showKey.toggle()
                    } label: {
                        Image(systemName: showKey ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("API Key")
            } footer: {
                Text("Key 存储在设备 Keychain 中，不会上传到任何服务器")
            }

            // Base URL & Model
            Section {
                HStack {
                    Text("Base URL")
                        .frame(width: 80, alignment: .leading)
                    TextField("https://api.openai.com/v1", text: $config.baseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                HStack {
                    Text("模型")
                        .frame(width: 80, alignment: .leading)
                    TextField("gpt-4o-mini", text: $config.model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("高级设置")
            } footer: {
                Text("支持所有 OpenAI 兼容接口，如 DeepSeek、Moonshot 等。Base URL 示例：https://api.deepseek.com/v1")
            }

            // 保存 + 测试
            Section {
                Button {
                    config.apiKey = apiKeyInput
                    saved = true
                    testResult = nil
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        saved = false
                    }
                } label: {
                    HStack {
                        Spacer()
                        if saved {
                            Label("已保存", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        } else {
                            Text("保存设置")
                        }
                        Spacer()
                    }
                }
                .disabled(apiKeyInput.isEmpty)

                // 测试连接
                Button {
                    // 先保存再测试
                    config.apiKey = apiKeyInput
                    testConnection()
                } label: {
                    HStack {
                        Spacer()
                        if isTesting {
                            ProgressView()
                                .padding(.trailing, 8)
                            Text("测试中...")
                        } else {
                            Label("测试连接", systemImage: "antenna.radiowaves.left.and.right")
                        }
                        Spacer()
                    }
                }
                .disabled(apiKeyInput.isEmpty || config.baseURL.isEmpty || config.model.isEmpty || isTesting)
            }

            // 测试结果
            if let result = testResult {
                Section("测试结果") {
                    switch result {
                    case .success(let reply):
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("连接成功")
                                    .font(.subheadline.bold())
                                Text("AI 回复: \(reply)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    case .failure(let error):
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("连接失败")
                                    .font(.subheadline.bold())
                                Text(error)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                }
            }

            // 当前状态
            Section("当前状态") {
                HStack {
                    Text("连接状态")
                    Spacer()
                    if config.isConfigured {
                        Label("已配置", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.subheadline)
                    } else {
                        Label("未配置", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .font(.subheadline)
                    }
                }
                if config.isConfigured {
                    HStack {
                        Text("当前模型")
                        Spacer()
                        Text(config.model)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            apiKeyInput = config.apiKey
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil
        Task {
            do {
                let reply = try await NetworkAIService.testConnection(config: config)
                testResult = .success(reply)
            } catch {
                testResult = .failure(error.localizedDescription)
            }
            isTesting = false
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
