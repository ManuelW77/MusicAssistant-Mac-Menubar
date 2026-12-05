import Foundation

// Feldnamen aus der Music-Assistant-Server-Quellcode-Recherche
// (music_assistant_models/media_items/media_item.py, _MediaItemBase), aber
// noch nicht gegen den echten Server verifiziert (siehe Tools/VerifyConnection).

public struct Playlist: Codable, Identifiable, Equatable, Sendable {
    struct ProviderMappingRef: Codable, Equatable, Sendable {
        let providerDomain: String
    }

    public let itemId: String
    public let provider: String
    public var name: String
    public var uri: String?
    public var favorite: Bool = false
    var image: MediaImageRef? = nil
    var metadata: MediaThumbnail? = nil
    var providerMappings: [ProviderMappingRef]? = nil

    public var id: String { itemId }

    public var imageProxyId: String? {
        image?.proxyId ?? metadata?.proxyId
    }

    /// Für Playlists zeigt die MA-Web-UI bewusst das Icon des Quell-Providers
    /// (YouTube/Apple Music/Spotify/…) statt "library" — gelesen aus dem
    /// ersten provider_mappings-Eintrag, mit provider als Fallback (z.B. für
    /// schlanke ItemMapping-Suchergebnisse ohne provider_mappings).
    public var sourceProviderDomain: String? {
        providerMappings?.first?.providerDomain ?? provider
    }

    public init(itemId: String, provider: String, name: String, uri: String? = nil, favorite: Bool = false) {
        self.itemId = itemId
        self.provider = provider
        self.name = name
        self.uri = uri
        self.favorite = favorite
    }

    // Custom init nur wegen `favorite`: seit MA 2.11 (music-assistant-models
    // 1.1.2xx) ist das Feld `bool | None` (True = Like, False = Dislike,
    // None = keine Angabe) und kommt als JSON-null. Der synthetisierte Decoder
    // wirft dabei — und ein einziger Fehlschlag lässt die ganze Liste bzw.
    // das ganze Suchergebnis scheitern. CodingKeys wird weiterhin synthetisiert.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        itemId = try container.decode(String.self, forKey: .itemId)
        provider = try container.decode(String.self, forKey: .provider)
        name = try container.decode(String.self, forKey: .name)
        uri = try container.decodeIfPresent(String.self, forKey: .uri)
        favorite = (try? container.decodeIfPresent(Bool.self, forKey: .favorite)) ?? false
        image = try? container.decodeIfPresent(MediaImageRef.self, forKey: .image)
        metadata = try? container.decodeIfPresent(MediaThumbnail.self, forKey: .metadata)
        providerMappings = try? container.decodeIfPresent([ProviderMappingRef].self, forKey: .providerMappings)
    }
}
