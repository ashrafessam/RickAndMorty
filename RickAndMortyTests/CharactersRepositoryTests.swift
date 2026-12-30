//
//  CharactersRepositoryTests.swift
//  RickAndMortyTests
//

import Foundation
import Testing
@testable import RickAndMorty

@MainActor
struct CharactersRepositoryTests {

    private let listURL = URL(string: "https://example.com/character")!

    @Test
    func returnsDownloadedPageWhenSavingFails() async throws {
        let page = CharactersPage.stub(results: [.stub(id: 1)])
        let repository = CharactersRepositoryImpl(
            apiClient: StubAPIClient(result: .success(page)),
            localStore: FailingLocalStore()
        )

        let result = try await repository.fetchCharacters(from: listURL)

        #expect(result.results.map(\.id) == [1])
    }
}
