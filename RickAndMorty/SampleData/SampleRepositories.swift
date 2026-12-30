//
//  SampleRepositories.swift
//  RickAndMorty
//

#if DEBUG
import Foundation
import UIKit

/// Invented people and drawn avatars, for screenshots that contain no show artwork.
/// Add the launch argument `-UseSampleData` to the scheme to turn it on.
enum SampleData {
    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-UseSampleData")
    }

    static let characters: [Character] = [
        person(1, "Amira Hassan", .alive, "Female", "Cairo", "Dubai", .systemOrange),
        person(2, "Omar Farid", .alive, "Male", "Alexandria", "Riyadh", .systemTeal),
        person(3, "Layla Nasser", .unknown, "Female", "Amman", "Doha", .systemPurple),
        person(4, "Karim Saleh", .alive, "Male", "Jeddah", "Jeddah", .systemBlue),
        person(5, "Nour Adel", .alive, "Female", "Giza", "Kuwait City", .systemPink),
        person(6, "Youssef Amin", .dead, "Male", "Aswan", "Cairo", .systemIndigo),
        person(7, "Salma Tarek", .alive, "Female", "Muscat", "Abu Dhabi", .systemGreen),
        person(8, "Hana Zaki", .unknown, "Female", "Luxor", "Manama", .systemBrown)
    ]

    static let episodes: [Episode] = [
        Episode(id: 1, name: "First Meeting", airDate: "January 5, 2026", code: "S01E01"),
        Episode(id: 2, name: "The Long Road", airDate: "January 12, 2026", code: "S01E02"),
        Episode(id: 3, name: "A New Plan", airDate: "January 19, 2026", code: "S01E03")
    ]

    private static func person(
        _ id: Int,
        _ name: String,
        _ status: CharacterStatus,
        _ gender: String,
        _ origin: String,
        _ location: String,
        _ color: UIColor
    ) -> Character {
        Character(
            id: id,
            name: name,
            status: status,
            species: "Human",
            gender: gender,
            origin: .init(name: origin),
            location: .init(name: location),
            image: avatar(id: id, color: color),
            episode: episodes.map { "https://example.com/episode/\($0.id)" }
        )
    }

    private static func avatar(id: Int, color: UIColor) -> URL? {
        let size = CGSize(width: 600, height: 600)

        let data = UIGraphicsImageRenderer(size: size).pngData { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            UIImage(systemName: "person.fill")?
                .withTintColor(.white, renderingMode: .alwaysOriginal)
                .draw(in: CGRect(x: 150, y: 150, width: 300, height: 300))
        }

        let url = URL.temporaryDirectory.appending(path: "sample-avatar-\(id).png")

        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}

@MainActor
final class SampleCharactersRepository: CharactersRepository {
    func fetchCharacters(from url: URL) async throws -> CharactersPage {
        let items = URLComponents(
            url: url,
            resolvingAgainstBaseURL: false
        )?.queryItems ?? []
        let name = items.first { $0.name == "name" }?.value ?? ""
        let status = items.first { $0.name == "status" }?.value

        let results = SampleData.characters.filter { character in
            let matchesName =
                name.isEmpty || character.name.localizedCaseInsensitiveContains(name)
            let matchesStatus =
                status == nil || character.status.rawValue.lowercased() == status

            return matchesName && matchesStatus
        }

        return CharactersPage(
            info: .init(count: results.count, pages: 1, next: nil, prev: nil),
            results: results
        )
    }

    func fetchCachedCharacters() throws -> [Character] {
        SampleData.characters
    }
}

@MainActor
final class SampleEpisodesRepository: EpisodesRepository {
    func fetchEpisodes(from urls: [URL]) async throws -> [Episode] {
        SampleData.episodes
    }
}
#endif
