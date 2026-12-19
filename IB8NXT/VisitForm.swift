import PhotosUI
import SwiftUI

struct VisitForm: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model = VisitFormViewModel()
    let save: (Visit) throws -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Shop") {
                    TextField("Shop name", text: $model.shop)
                        .textInputAutocapitalization(.words)
                }
                Section("Outcome") {
                    Picker("Outcome", selection: $model.outcome) {
                        ForEach(Outcome.allCases, id: \.self) { item in
                            Text(item.title).tag(Optional(item))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Shop front") {
                    if let photo = model.photo {
                        ShopPhoto(data: photo)
                    }
                    if model.selection != nil {
                        ProgressView("Preparing photo…")
                    } else {
                        PhotosPicker(selection: $model.selection, matching: .images) {
                            Label(model.photo == nil ? "Add photo" : "Replace photo", systemImage: "photo")
                        }
                        if model.photo != nil {
                            Button("Remove photo", role: .destructive) { model.removePhoto() }
                        }
                    }
                }
                Section("Note") {
                    TextField("Optional details", text: $model.note, axis: .vertical)
                        .lineLimit(3...8)
                }
            }
            .task(id: model.selection) { await model.loadPhoto() }
            .alert("Couldn’t load photo", isPresented: $model.photoFailed) {
                Button("OK") {}
            } message: {
                Text("Choose a photo stored on this phone and try again.")
            }
            .navigationTitle("Log visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if model.submit(using: save) { dismiss() }
                    }
                    .disabled(!model.canSave)
                }
            }
            .alert("Visit couldn’t be saved", isPresented: $model.saveFailed) {
                Button("OK") {}
            } message: {
                Text("Check your available storage and try again.")
            }
        }
    }
}
