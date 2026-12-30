//
//  CharactersSearchTests.swift
//  RickAndMortyTests
//

import Foundation
import Testing
@testable import RickAndMorty

@MainActor
struct CharactersSearchTests {

    @Test
    func sendsNameAndStatusToTheAPI() async throws {
        let repository = MockCharactersRepository()
        repository.result = .success(.stub(results: [.stub(id: 47)]))
        let viewModel = CharactersViewModel(
            repository: repository,
            searchDelay: .zero
        )

        viewModel.searchText = " Birdperson "
        viewModel.selectedStatus = .alive
        await viewModel.loadCharactersIfNeeded()

        let url = try #require(repository.requestedURLs.last)
        let items = URLComponents(
            url: url,
            resolvingAgainstBaseURL: false
        )?.queryItems

        #expect(items == [
            URLQueryItem(name: "name", value: "Birdperson"),
            URLQueryItem(name: "status", value: "alive")
        ])
        #expect(viewModel.characters.map(\.id) == [47])
    }

    @Test
    func showsNoCharactersWhenSearchHasNoMatches() async {
        let repository = MockCharactersRepository()
        repository.results = [
            .success(.stub(results: [.stub(id: 1)])),
            .success(.empty)
        ]
        let viewModel = CharactersViewModel(
            repository: repository,
            searchDelay: .zero
        )

        await viewModel.loadCharactersIfNeeded()
        viewModel.searchText = "zzz"
        await viewModel.loadCharactersIfNeeded()

        #expect(viewModel.characters.isEmpty)
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.hasLoaded)
    }

    @Test
    func doesNotRequestTheSameSearchTwice() async {
        let repository = MockCharactersRepository()
        repository.result = .success(.stub(results: [.stub(id: 1)]))
        let viewModel = CharactersViewModel(
            repository: repository,
            searchDelay: .zero
        )

        await viewModel.loadCharactersIfNeeded()
        await viewModel.loadCharactersIfNeeded()

        #expect(repository.requestedURLs.count == 1)
    }

    @Test
    func loadsNextPageOnce() async {
        let repository = MockCharactersRepository()
        repository.results = [
            .success(.stub(
                results: [.stub(id: 1)],
                next: "https://example.com/character?page=2"
            )),
            .success(.stub(
                results: [.stub(id: 2)],
                next: "https://example.com/character?page=3"
            ))
        ]
        let viewModel = CharactersViewModel(repository: repository)

        await viewModel.fetchCharacters()
        await viewModel.loadNextPage()

        #expect(repository.requestedURLs.count == 2)
        #expect(viewModel.characters.map(\.id) == [1, 2])
    }

    @Test
    func searchesSavedCharactersWhenTheRequestFails() async {
        let repository = MockCharactersRepository()
        repository.result = .failure(APIError.invalidResponse)
        repository.cachedCharacters = [
            .stub(id: 1, name: "Amira", status: .alive),
            .stub(id: 2, name: "Omar", status: .dead)
        ]
        let viewModel = CharactersViewModel(
            repository: repository,
            searchDelay: .zero
        )

        viewModel.searchText = "oma"
        await viewModel.loadCharactersIfNeeded()

        #expect(viewModel.characters.map(\.name) == ["Omar"])
        #expect(viewModel.isShowingSavedCharacters)
        #expect(viewModel.noticeMessage != nil)
    }

    @Test
    func removesOfflineNoticeAfterSuccessfulRefresh() async {
        let repository = MockCharactersRepository()
        repository.results = [
            .failure(APIError.invalidResponse),
            .success(.stub(results: [.stub(id: 1)]))
        ]
        repository.cachedCharacters = [.stub(id: 1)]
        let viewModel = CharactersViewModel(repository: repository)

        await viewModel.fetchCharacters()
        #expect(viewModel.noticeMessage != nil)

        await viewModel.refreshCharacters()
        #expect(viewModel.noticeMessage == nil)
        #expect(!viewModel.isShowingSavedCharacters)
    }
}
