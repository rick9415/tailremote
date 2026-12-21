import SwiftUI

struct HostListView: View {
    @EnvironmentObject private var store: HostStore
    @State private var editing: SavedHost?
    @State private var showScanner = false
    @State private var connected: SavedHost?

    var body: some View {
        NavigationStack {
            Group {
                if store.hosts.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(store.hosts) { host in
                            Button { connected = host } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(host.name).font(.headline)
                                    Text(host.url).font(.caption).foregroundStyle(.secondary)
                                        .lineLimit(1).truncationMode(.middle)
                                }
                                .padding(.vertical, 4)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.hosts.removeAll { $0.id == host.id }
                                } label: { Label("Delete", systemImage: "trash") }
                                Button { editing = host } label: {
                                    Label("Edit", systemImage: "pencil")
                                }.tint(.blue)
                            }
                        }
                        .onMove { store.hosts.move(fromOffsets: $0, toOffset: $1) }
                    }
                }
            }
            .navigationTitle("TailRemote")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showScanner = true } label: { Image(systemName: "qrcode.viewfinder") }
                    Button { editing = SavedHost(name: "", url: "") } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $editing) { host in
                HostEditView(host: host) { store.upsert($0) }
            }
            .sheet(isPresented: $showScanner) {
                QRScannerSheet { payload in
                    showScanner = false
                    guard let url = HostStore.normalize(payload) else { return }
                    var h = SavedHost(name: HostStore.defaultName(for: url), url: url.absoluteString)
                    if let existing = store.hosts.first(where: { $0.url == h.url }) { h = existing }
                    store.upsert(h)
                    // let the scanner sheet finish dismissing before presenting the session
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { connected = h }
                }
            }
            .fullScreenCover(item: $connected) { host in
                RemoteSessionView(host: host)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "display").font(.system(size: 48)).foregroundStyle(.secondary)
            Text("No hosts yet").font(.title3.bold())
            Text("Scan the QR code shown by the TailRemote host, or add\nhttps://<machine>.ts.net:7443 manually.")
                .multilineTextAlignment(.center).font(.subheadline).foregroundStyle(.secondary)
            HStack {
                Button { showScanner = true } label: { Label("Scan QR", systemImage: "qrcode.viewfinder") }
                    .buttonStyle(.borderedProminent)
                Button { editing = SavedHost(name: "", url: "") } label: { Label("Add", systemImage: "plus") }
                    .buttonStyle(.bordered)
            }
        }
        .padding()
    }
}

struct HostEditView: View {
    @Environment(\.dismiss) private var dismiss
    @State var host: SavedHost
    var onSave: (SavedHost) -> Void

    private var normalized: URL? { HostStore.normalize(host.url) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Host") {
                    TextField("Name (optional)", text: $host.name)
                    TextField("mybox.tailnet.ts.net or http://192.168.1.10:7443/t/TOKEN", text: $host.url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                if let u = normalized {
                    Section("Will open") { Text(u.absoluteString).font(.footnote.monospaced()) }
                }
            }
            .navigationTitle(host.url.isEmpty ? "Add Host" : "Edit Host")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let u = normalized else { return }
                        var h = host
                        h.url = u.absoluteString
                        if h.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            h.name = HostStore.defaultName(for: u)
                        }
                        onSave(h)
                        dismiss()
                    }
                    .disabled(normalized == nil)
                }
            }
        }
    }
}
