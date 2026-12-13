import SwiftUI
import UniformTypeIdentifiers
import MobileCoreServices

/// Document picker: lets the user import source files (.c/.cpp/.m/.mm/.swift)
/// from anywhere (Files app, iCloud, Downloads, etc.) without leaving Henge-Xcode.
struct DocumentPicker: UIViewControllerRepresentable {
    var onPick: ([URL]) -> Void

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: DocumentPicker
        init(_ parent: DocumentPicker) { self.parent = parent }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.onPick(urls)
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {}
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [
            .sourceCode, .cSource, .objectiveCSource, .swiftSource,
            UTType(filenameExtension: "cpp")!, UTType(filenameExtension: "h")!,
            UTType(filenameExtension: "hpp")!, UTType.folder
        ]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
}

/// Import button: opens the document picker so the user can add source files
/// from anywhere on the device (Files app, iCloud, Downloads, AirDrop, etc.).
struct ImportButton: View {
    var onImport: ([URL]) -> Void

    var body: some View {
        DocumentPicker(onPick: { urls in
            // Copy imported files into the app's Documents folder so they persist
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            var imported: [URL] = []
            for url in urls {
                let dest = docs.appendingPathComponent(url.lastPathComponent)
                try? FileManager.default.removeItem(at: dest)
                try? FileManager.default.copyItem(at: url, to: dest)
                imported.append(dest)
            }
            onImport(imported)
        })
    }
}
