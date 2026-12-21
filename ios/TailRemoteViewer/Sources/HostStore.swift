import Foundation

struct SavedHost: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var url: String
}

final class HostStore: ObservableObject {
    private static let key = "savedHosts.v1"

    @Published var hosts: [SavedHost] = [] {
        didSet { save() }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode([SavedHost].self, from: data) {
            hosts = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(hosts) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    func upsert(_ host: SavedHost) {
        if let i = hosts.firstIndex(where: { $0.id == host.id }) {
            hosts[i] = host
        } else {
            hosts.append(host)
        }
    }

    /// Normalizes user input or a scanned QR payload into a loadable URL.
    /// - "mybox.tailnet.ts.net"        -> https://mybox.tailnet.ts.net:7443/
    /// - "192.168.1.10:7443/t/ABC"     -> http://192.168.1.10:7443/t/ABC   (LAN / VPN mode)
    /// - "HTTP://10.0.0.2:7443/T/ABC"  -> scheme lowercased, path kept as-is
    static func normalize(_ raw: String) -> URL? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }

        if let r = s.range(of: "://") {
            s = String(s[..<r.lowerBound]).lowercased() + String(s[r.lowerBound...])
        } else {
            let hostPart = s.split(separator: "/", maxSplits: 1).first.map(String.init) ?? s
            let hostOnly = hostPart.split(separator: ":").first.map(String.init) ?? hostPart
            // Tailscale MagicDNS names have valid certs -> https; bare IPs are LAN mode -> http.
            let isIP = hostOnly.allSatisfy { $0.isNumber || $0 == "." }
            s = (isIP ? "http://" : "https://") + s
        }

        guard var comps = URLComponents(string: s),
              let scheme = comps.scheme, scheme == "http" || scheme == "https",
              comps.host?.isEmpty == false else { return nil }
        if comps.port == nil { comps.port = 7443 }
        if comps.path.isEmpty { comps.path = "/" }
        return comps.url
    }

    static func defaultName(for url: URL) -> String {
        guard let host = url.host else { return url.absoluteString }
        if host.hasSuffix(".ts.net") {
            return String(host.split(separator: ".").first ?? Substring(host))
        }
        return host
    }
}
