//
//  CharactersLocalStoreTests.swift
//  RickAndMortyTests
//

import Foundation
import SwiftData
import Testing
@testable import RickAndMorty

@MainActor
struct CharactersLocalStoreTests {

    @Test
    func keepsEpisodesAndUpdatesExistingCharacters() throws {
        let container = try ModelContainer(
            for: CachedCharacter.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let store = CharactersLocalStore(modelContext: container.mainContext)
        let episodes = [
            "https://example.com/episode/1",
            "https://example.com/episode/2"
        ]

        try store.save([.stub(id: 1, name: "Old Name")])
        try store.save([.stub(id: 1, name: "New Name", episode: episodes)])

        let saved = try store.fetchAll()

        #expect(saved.count == 1)
        #expect(saved.first?.name == "New Name")
        #expect(saved.first?.episode == episodes)
    }
}
