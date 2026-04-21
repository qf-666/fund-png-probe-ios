import SwiftUI

struct ContentView: View {
    @StateObject private var loader = PNGProbeLoader()
    @State private var fundCode = "110011"
    @State private var endpoint: ProbeEndpoint = .directJ4
    @State private var sessionMode: ProbeSessionMode = .shared
    @State private var renderMode: ProbeRenderMode = .decodeAndDisplay

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    inputSection
                    actionSection
                    statusSection
                    imageSection
                    historySection
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("PNG 探针")
        }
    }

    private var inputSection: some View {
        sectionCard(title: "诊断参数") {
            VStack(alignment: .leading, spacing: 12) {
                TextField("基金代码", text: $fundCode)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)

                Picker("请求目标", selection: $endpoint) {
                    ForEach(ProbeEndpoint.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                Picker("会话模式", selection: $sessionMode) {
                    ForEach(ProbeSessionMode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                Picker("渲染模式", selection: $renderMode) {
                    ForEach(ProbeRenderMode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var actionSection: some View {
        sectionCard(title: "执行") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Button {
                        loader.runSingleRequest(
                            code: fundCode,
                            endpoint: endpoint,
                            sessionMode: sessionMode,
                            renderMode: renderMode
                        )
                    } label: {
                        Label("单次请求", systemImage: "bolt.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        loader.runSequentialStress(
                            code: fundCode,
                            endpoint: endpoint,
                            sessionMode: sessionMode,
                            renderMode: renderMode,
                            repeatCount: 20
                        )
                    } label: {
                        Label("顺序 20 次请求", systemImage: "repeat")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Button(role: .destructive) {
                    loader.clear()
                } label: {
                    Label("清空结果", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                if loader.isLoading {
                    ProgressView("请求进行中…")
                        .font(.subheadline)
                }
            }
        }
    }

    private var statusSection: some View {
        sectionCard(title: "状态") {
            VStack(spacing: 10) {
                statusRow(title: "最近 URL", value: loader.lastURL)
                statusRow(title: "最近状态码", value: loader.lastStatusCode.map(String.init) ?? "--")
                statusRow(title: "Content-Type", value: loader.lastContentType)
                statusRow(title: "字节数", value: "\(loader.lastByteCount)")
                statusRow(title: "最近尝试", value: "\(loader.lastAttempt)")
                statusRow(title: "最近错误", value: loader.lastError)
            }
        }
    }

    @ViewBuilder
    private var imageSection: some View {
        if let image = loader.image {
            sectionCard(title: "图片预览") {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var historySection: some View {
        sectionCard(title: "最近请求历史") {
            VStack(spacing: 12) {
                if loader.history.isEmpty {
                    Text("暂无记录")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ForEach(loader.history) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(item.timestamp.formatted(date: .omitted, time: .standard)) · 第 \(item.attempt) 次 · \(item.endpoint.rawValue)")
                                .font(.subheadline.weight(.semibold))
                            Text(item.urlText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                            Text("session=\(item.sessionMode.rawValue) · render=\(item.renderMode.rawValue) · status=\(item.statusCode.map(String.init) ?? "--") · bytes=\(item.byteCount) · decode=\(item.didDecode ? "yes" : "no")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let errorMessage = item.errorMessage {
                                Text("error: \(errorMessage)")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            content()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func statusRow(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.medium))
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
