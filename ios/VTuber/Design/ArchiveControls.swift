#if os(iOS)
import SwiftUI
import UniformTypeIdentifiers

private struct HistoryDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(_ data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let content = configuration.file.regularFileContents else { throw SourceError.invalid }
        data = content
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct ArchiveControls: View {
    let archive: Archive
    let busy: Bool
    let restore: (URL) -> Void
    @State private var selecting = false
    @State private var exporting = false
    @State private var document: HistoryDocument?
    @State private var status = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("历史备份").font(.headline)
            Text("可导入 Scripting 历史或本应用的 JSON 备份。仅补充缺失记录，保留现有值。导出只包含统计数据。")
                .font(.footnote).foregroundStyle(.secondary)
            HStack {
                Button { selecting = true } label: {
                    Text("导入 JSON").actionLabel()
                }
                Spacer()
                Button {
                    do {
                        document = HistoryDocument(try HistoryExchange.export(archive))
                        exporting = true
                    } catch { status = "无法创建备份" }
                } label: {
                    Text("导出历史").actionLabel()
                }
            }
            .font(.subheadline.bold()).disabled(busy)
            if !status.isEmpty { Text(status).font(.footnote).foregroundStyle(.secondary) }
        }
        .fileImporter(isPresented: $selecting, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                status = ""
                restore(url)
            case .failure:
                status = "未能读取所选文件"
            }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "VTuber-History-\(UTC.iso(UTC.today))") { result in
            switch result {
            case .success: status = "已导出历史"
            case .failure: status = "未能导出历史"
            }
            document = nil
        }
    }
}
#endif
