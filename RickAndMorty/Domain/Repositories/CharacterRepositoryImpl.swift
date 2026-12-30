//
//  CharactersRepositoryImpl.swift
//  RickAndMorty
//
//  Created by Ashraf on 19/10/2026.
//

import Foundation
import OSLog

@MainActor
final class CharactersRepositoryImpl: CharactersRepository {
    private let apiClient: any APIClientProtocol
    private let localStore: any CharactersLocalStoreProtocol
    private let logger = Logger(
        subsystem: "com.ashraf.RickAndMorty",
        category: "CharactersRepository"
    )

    init(
        apiClient: any APIClientProtocol,
        localStore: any CharactersLocalStoreProtocol
    ) {
        self.apiClient = apiClient
        self.localStore = localStore
    }

    func fetchCharacters(from url: URL) async throws -> CharactersPage {
        let page = try await apiClient.request(
            from: url,
            as: CharactersPage.self
        )

        // Saving only supports offline use. If it fails, the downloaded page is still valid.
        do {
            try localStore.save(page.results)
        } catch {
            logger.error("Couldn't save characters: \(error.localizedDescription)")
        }

        return page
    }


    func fetchCachedCharacters() throws -> [Character] {
        try localStore.fetchAll()
    }
    
    
}
