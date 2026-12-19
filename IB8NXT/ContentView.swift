import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var phase
    @State private var model = VisitsViewModel()
    @State private var adding = false

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                let today = model.visits(on: context.date)
                let pending = model.pendingCount
                List {
                    Section {
                        HStack {
                            Label("Logged  \(today.count)", systemImage: "storefront")
                            Spacer()
                            Label("Pending  \(pending)", systemImage: "icloud.and.arrow.up")
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .listRowBackground(Color(red: 0.02, green: 0.32, blue: 0.31))
                    } header: {
                        Text(context.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    } footer: {
                        if model.syncSaveFailed {
                            Text("Couldn’t save sync status. Retrying automatically.")
                        } else if pending > 0 {
                            Text("Saved on this phone. Pending visits from all days retry automatically.")
                        }
                    }

                    if model.loadFailed {
                        ContentUnavailableView {
                            Label("Can’t open visit log", systemImage: "exclamationmark.triangle")
                        } actions: {
                            Button("Try again") { model.reload() }
                        }
                    } else if today.isEmpty {
                        ContentUnavailableView("No visits yet", systemImage: "storefront",
                                               description: Text("Log your first stop, even without signal."))
                    } else {
                        ForEach(today) { VisitRow(visit: $0) }
                    }
                }
            }
            .navigationTitle("Today’s visits")
            .toolbar {
                Menu {
                    Toggle("Simulate offline", isOn: $model.offline)
                    Button("Retry sync") { model.sync() }
                } label: {
                    Label(model.offline ? "Offline" : "Sync options",
                          systemImage: model.offline ? "icloud.slash" : "arrow.triangle.2.circlepath")
                        .labelStyle(.titleAndIcon)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button { adding = true } label: {
                    Label("Log visit", systemImage: "plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(model.loadFailed)
                .padding()
                .background(.bar)
            }
            .sheet(isPresented: $adding) {
                VisitForm(save: model.add)
            }
            .task(id: phase) {
                guard phase == .active else { return }
                await model.runSyncLoop()
            }
        }
        .tint(.teal)
    }
}

private struct VisitRow: View {
    let visit: Visit

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(visit.shop).font(.headline)
                Spacer()
                Text(visit.date, style: .time).foregroundStyle(.secondary)
            }
            Text(visit.outcome.title).font(.subheadline.bold())
            if let photo = visit.photo {
                ShopPhoto(data: photo)
            }
            if !visit.note.isEmpty {
                Text(visit.note).foregroundStyle(.secondary)
            }
            Label(visit.synced ? "Synced" : "Pending",
                  systemImage: visit.synced ? "checkmark.icloud" : "clock")
                .font(.caption.bold())
                .foregroundStyle(visit.synced ? Color.teal : .orange)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
