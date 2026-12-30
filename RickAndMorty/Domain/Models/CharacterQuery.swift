//
//  CharacterQuery.swift
//  RickAndMorty
//

import Foundation

/// The search text and status filter, sent to the API so that results come
/// from every character and not only the ones already loaded.
struct CharacterQuery {
    let name: String
    let status: CharacterStatus?

    init(name: String = "", status: CharacterStatus? = nil) {
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.status = status
    }

    var url: URL {
        var queryItems: [URLQueryItem] = []

        if !name.isEmpty {
            queryItems.append(URLQueryItem(name: "name", value: name))
        }

        if let status {
            queryItems.append(
                URLQueryItem(name: "status", value: status.rawValue.lowercased())
            )
        }

        let url = APIConstants.baseURL.appending(path: "character")
        return queryItems.isEmpty ? url : url.appending(queryItems: queryItems)
    }

    /// Applies the same search to characters saved on the device.
    func matches(_ character: Character) -> Bool {
        let matchesName =
            name.isEmpty || character.name.localizedCaseInsensitiveContains(name)
        let matchesStatus = status == nil || character.status == status

        return matchesName && matchesStatus
    }
}
