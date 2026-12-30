//
//  TestHelpers.swift
//  RickAndMortyTests
//

import Foundation
@testable import RickAndMorty

@MainActor
final class StubAPIClient: APIClientProtocol {
    private let result: Result<CharactersPage, Error>

    init(result: Result<CharactersPage, Error>) {
        self.result = result
    }

    func request<T: Decodable>(
        from url: URL,
        as type: T.Type
    ) async throws -> T {
        guard let value = try result.get() as? T else {
            throw APIError.invalidResponse
        }
        return value
    }
}

@MainActor
final class FailingLocalStore: CharactersLocalStoreProtocol {
    private struct SaveError: Error {}

    func save(_ characters: [Character]) throws {
        throw SaveError()
    }

    func fetchAll() throws -> [Character] {
        []
    }
}

@MainActor
extension Character {
    static func stub(
        id: Int,
        name: String = "Sample Character",
        status: CharacterStatus = .alive,
        episode: [String] = []
    ) -> Character {
        Character(
            id: id,
            name: name,
            status: status,
            species: "Human",
            gender: "Female",
            origin: .init(name: "Earth"),
            location: .init(name: "Earth"),
            image: nil,
            episode: episode
        )
    }
}

@MainActor
extension CharactersPage {
    static func stub(
        results: [Character],
        next: String? = nil
    ) -> CharactersPage {
        CharactersPage(
            info: .init(
                count: results.count,
                pages: 1,
                next: next,
                prev: nil
            ),
            results: results
        )
    }
}
