import Foundation

public enum FormeStore {
    public static func loadProfile() -> ShopperProfile? {
        guard let url = file("profile.json"), let data = try? Data(contentsOf: url) else { return nil }
        return (try? JSONDecoder().decode(ShopperProfile.self, from: data))?.sanitized()
    }

    public static func save(profile: ShopperProfile) {
        write(profile, name: "profile.json")
    }

    public static func loadLooks() -> [OutfitBundle] {
        guard let url = file("looks.json"), let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([OutfitBundle].self, from: data)) ?? []
    }

    public static func save(looks: [OutfitBundle]) {
        write(looks, name: "looks.json")
    }

    public static func clear() {
        for name in ["profile.json", "looks.json"] {
            if let url = file(name) { try? FileManager.default.removeItem(at: url) }
        }
    }

    private static func write<T: Encodable>(_ value: T, name: String) {
        guard let url = file(name) else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private static func file(_ name: String) -> URL? {
        let manager = FileManager.default
        guard let base = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let folder = base.appendingPathComponent("Forme", isDirectory: true)
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent(name)
    }
}
