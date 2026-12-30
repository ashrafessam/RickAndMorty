//
//  CharactersViewModel.swift
//  RickAndMorty
//
//  Created by Ashraf on 19/10/2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class CharactersViewModel {
    
    // MARK: - State
    private(set) var characters: [Character] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var paginationErrorMessage: String?
    private(set) var refreshErrorMessage: String?
    private(set) var nextPageURL: URL?
    private(set) var isLoadingNextPage = false
    private(set) var hasLoaded = false
    private(set) var isShowingSavedCharacters = false
    
    var searchText = ""
    var selectedSort: SortOption = .default
    var selectedStatus: StatusFilter = .all
    
    // MARK: - Dependencies
    private let repository: any CharactersRepository
    private let searchDelay: Duration

    // MARK: - Request Tracking
    /// Goes up with every new load, so that late answers to older requests are ignored.
    private var currentRequest = 0
    private var loadedURL: URL?
    private var lastRequestedName = ""
    private var isRefreshing = false

    // MARK: - Initialization
    init(
        repository: any CharactersRepository,
        searchDelay: Duration = .milliseconds(350)
    ) {
        self.repository = repository
        self.searchDelay = searchDelay
    }

    // MARK: - Filter & Sort Types
    enum StatusFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case alive = "Alive"
        case dead = "Dead"
        case unknown = "Unknown"
        
        var id: String { rawValue }
        
        var characterStatus: CharacterStatus? {
            switch self {
            case .all:
                return nil
            case .alive:
                return .alive
            case .dead:
                return .dead
            case .unknown:
                return .unknown
            }
        }
    }
    
    enum SortOption: String, CaseIterable, Identifiable {
        case `default` = "Default"
        case nameAscending = "Name A–Z"
        case nameDescending = "Name Z–A"
        
        var id: String { rawValue }
    }

    // MARK: - Computed Properties
    /// The first page for the current search text and status filter.
    var charactersURL: URL {
        query.url
    }

    private var query: CharacterQuery {
        CharacterQuery(
            name: searchText,
            status: selectedStatus.characterStatus
        )
    }

    /// The API has no sort option, so sorting covers the characters loaded so far.
    var sortedCharacters: [Character] {
        switch selectedSort {
        case .default:
            return characters

        case .nameAscending:
            return characters.sorted {
                $0.name.localizedCompare($1.name) == .orderedAscending
            }

        case .nameDescending:
            return characters.sorted {
                $0.name.localizedCompare($1.name) == .orderedDescending
            }
        }
    }

    /// Shown above the list when it is out of date or came from the device.
    var noticeMessage: String? {
        guard isShowingSavedCharacters else { return refreshErrorMessage }

        return refreshErrorMessage == nil
            ? "Couldn't reach the server. Showing saved characters."
            : "Still can't reach the server. Showing saved characters."
    }

    // MARK: - Public Methods
    /// Call when the search text or status filter changes. Waits briefly while the user types.
    func loadCharactersIfNeeded() async {
        let query = self.query
        guard query.url != loadedURL else { return }

        if query.name != lastRequestedName {
            try? await Task.sleep(for: searchDelay)
            guard !Task.isCancelled else { return }
        }

        await fetchCharacters()
    }

    func fetchCharacters() async {
        let query = self.query
        currentRequest += 1
        let request = currentRequest

        lastRequestedName = query.name
        isLoading = true
        isLoadingNextPage = false
        errorMessage = nil
        paginationErrorMessage = nil
        refreshErrorMessage = nil

        defer {
            if request == currentRequest {
                isLoading = false
            }
        }

        do {
            let page = try await repository.fetchCharacters(from: query.url)

            guard isCurrent(request, url: query.url) else { return }
            showFirstPage(page, from: query.url)
        } catch {
            guard isCurrent(request, url: query.url) else { return }
            showSavedCharacters(for: query)
        }
    }

    func loadNextPage() async {
        guard
            !isLoading,
            !isLoadingNextPage,
            !isRefreshing,
            let url = nextPageURL
        else {
            return
        }

        let request = currentRequest

        paginationErrorMessage = nil
        isLoadingNextPage = true

        defer {
            if request == currentRequest {
                isLoadingNextPage = false
            }
        }

        do {
            let page = try await repository.fetchCharacters(from: url)
            guard request == currentRequest else { return }

            var existingIDs = Set(characters.map(\.id))

            let newCharacters = page.results.filter { character in
                existingIDs.insert(character.id).inserted
            }

            characters.append(contentsOf: newCharacters)
            nextPageURL = page.info.next.flatMap { URL(string: $0) }
        } catch {
            guard request == currentRequest, !Task.isCancelled else { return }
            paginationErrorMessage =
            "Failed to load more characters. Please try again."
        }
    }

    func refreshCharacters() async {
        guard !isLoading, !isLoadingNextPage, !isRefreshing else { return }

        let request = currentRequest
        let url = charactersURL

        refreshErrorMessage = nil
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let page = try await repository.fetchCharacters(from: url)

            guard isCurrent(request, url: url) else { return }
            showFirstPage(page, from: url)
        } catch {
            guard isCurrent(request, url: url) else { return }
            refreshErrorMessage = "Failed to refresh characters. Please try again."
        }
    }

    // MARK: - Private Methods
    /// False when a newer request has started, the search has changed, or the task was cancelled.
    private func isCurrent(_ request: Int, url: URL) -> Bool {
        request == currentRequest && url == charactersURL && !Task.isCancelled
    }

    private func showFirstPage(_ page: CharactersPage, from url: URL) {
        characters = page.results
        nextPageURL = page.info.next.flatMap { URL(string: $0) }
        loadedURL = url
        hasLoaded = true
        isShowingSavedCharacters = false
        errorMessage = nil
        paginationErrorMessage = nil
        refreshErrorMessage = nil
    }

    private func showSavedCharacters(for query: CharacterQuery) {
        hasLoaded = true

        let savedCharacters = (try? repository.fetchCachedCharacters()) ?? []

        guard !savedCharacters.isEmpty else {
            loadedURL = nil
            isShowingSavedCharacters = false
            errorMessage = "Failed to load characters. Please try again."
            return
        }

        characters = savedCharacters.filter { query.matches($0) }
        nextPageURL = nil
        loadedURL = query.url
        isShowingSavedCharacters = true
    }
}
