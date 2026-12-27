import ShadowTrackerCore
import SwiftUI

/// Only the explicit import action can persist and poll a discovery result.
struct LocalAccountsView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let onImported: () -> Void
    let onManual: () -> Void
    let onCancel: () -> Void
    var discover: @Sendable () throws -> [AccountProfile] = { try AccountDiscovery.scan() }
    @State private var found: [AccountProfile]?
    @State private var selected = Set<UUID>()
    @State private var scan = 0
    @State private var failure: String?

    private var candidates: [AccountProfile] {
        Array(AccountDiscovery.merge(discovered: found ?? [], into: engine.profiles).dropFirst(engine.profiles.count))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Choose accounts to track").font(.title2.weight(.semibold))
            Text("ShadowTracker looks for local profiles and Keychain entries. Only selected accounts will contact their providers. You can pause tracking in Settings.")
                .foregroundStyle(.primary.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
            if let found {
                if failure != nil && found.isEmpty {
                    ContentUnavailableView("Couldn’t scan local profiles", systemImage: "folder.badge.questionmark")
                } else if candidates.isEmpty {
                    ContentUnavailableView(
                        found.isEmpty ? "No local profiles found" : "All local profiles are already listed",
                        systemImage: "person.crop.circle",
                        description: Text(found.isEmpty ? "Add an account to sign in or choose a folder." : "Check Settings → Accounts for paused profiles.")
                    )
                } else {
                    List(candidates) { candidate in
                        Toggle(isOn: Binding(
                            get: { selected.contains(candidate.id) },
                            set: { if $0 { selected.insert(candidate.id) } else { selected.remove(candidate.id) } }
                        )) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(candidate.label).fontWeight(.medium)
                                Text(candidate.authSource.summary)
                                    .font(.callout).foregroundStyle(.primary.opacity(0.88))
                                    .truncationMode(.middle).lineLimit(1)
                            }
                        }
                        .toggleStyle(.checkbox)
                        .padding(.vertical, 3)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
            } else {
                ProgressView("Looking for profiles…").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if let failure { Text(failure).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Button("Scan Again") { scan += 1 }.disabled(found == nil || engine.isDemoMode)
                Spacer()
                Button("Cancel", action: onCancel).keyboardShortcut(.cancelAction)
                if found != nil && candidates.isEmpty {
                    Button("Add Account…", action: onManual).keyboardShortcut(.defaultAction)
                } else {
                    Button(selected.isEmpty ? "Add Selected" : "Add Selected (\(selected.count))") {
                        let chosen = candidates.filter { selected.contains($0.id) }
                        if engine.importProfiles(chosen) > 0 { onImported() }
                        else { failure = engine.persistenceError ?? "These accounts could not be added. Scan again." }
                    }
                    .disabled(selected.isEmpty || engine.isDemoMode)
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(20).frame(width: 510, height: 420)
        .background(Color(nsColor: .windowBackgroundColor))
        .onChange(of: engine.isDemoMode) { if engine.isDemoMode { onCancel() } }
        .task(id: scan) {
            guard !engine.isDemoMode else { return }
            found = nil
            selected = []
            failure = nil
            do {
                let results = try await Task.detached(priority: .userInitiated, operation: discover).value
                guard !Task.isCancelled, !engine.isDemoMode else { return }
                found = results
            } catch {
                guard !Task.isCancelled, !engine.isDemoMode else { return }
                failure = "Check folder access and scan again, or add an account manually."
                found = []
            }
        }
    }
}
