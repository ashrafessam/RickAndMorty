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

    @Test
    func treatsNotFoundSearchAsNoResults() async throws {
        let repository = CharactersRepositoryImpl(
            apiClient: StubAPIClient(
                result: .failure(APIError.httpError(statusCode: 404))
            ),
            localStore: FailingLocalStore()
        )
        let searchURL = CharacterQuery(name: "zzz").url

        let result = try await repository.fetchCharacters(from: searchURL)

        #expect(result.results.isEmpty)
        #expect(result.info.next == nil)
    }

    @Test
    func keepsNotFoundAsErrorWithoutSearch() async {
        let repository = CharactersRepositoryImpl(
            apiClient: StubAPIClient(
                result: .failure(APIError.httpError(statusCode: 404))
            ),
            localStore: FailingLocalStore()
        )

        await #expect(throws: APIError.self) {
            _ = try await repository.fetchCharacters(from: listURL)
        }
    }
}
