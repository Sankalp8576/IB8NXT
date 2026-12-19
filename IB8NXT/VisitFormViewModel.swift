import Foundation
import PhotosUI
import SwiftUI
import Observation

@MainActor
@Observable
final class VisitFormViewModel {
    var shop = ""
    var outcome: Outcome?
    var note = ""
    private(set) var photo: Data?
    var selection: PhotosPickerItem?
    var photoFailed = false
    var saveFailed = false

    private var name: String { shop.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canSave: Bool { !name.isEmpty && outcome != nil && selection == nil }

    func loadPhoto() async {
        guard let item = selection else { return }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let thumbnail = await image.byPreparingThumbnail(ofSize: CGSize(width: 1024, height: 1024)),
                  let jpeg = thumbnail.jpegData(compressionQuality: 0.75) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            guard !Task.isCancelled else { return }
            photo = jpeg
        } catch {
            guard !Task.isCancelled else { return }
            photoFailed = true
        }
        selection = nil
    }

    func removePhoto() {
        photo = nil
    }

    func submit(using save: (Visit) throws -> Void) -> Bool {
        guard canSave, let outcome else { return false }
        do {
            try save(Visit(shop: name, outcome: outcome, note: note, photo: photo))
            saveFailed = false
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}
