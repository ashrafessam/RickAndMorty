# Rick and Morty Characters

A native iOS app, built with SwiftUI, for browsing characters from the public [Rick and Morty API](https://rickandmortyapi.com). It loads characters page by page, keeps a local copy for offline use, and shows each character's details and episodes.

I built it as a personal sample project to show how I structure, test and document a small iOS app.

## Screenshots

| Characters | Details | Episodes |
| :---: | :---: | :---: |
| <img src="Screenshots/characters.png" width="240" alt="List of characters with avatar, species and status"> | <img src="Screenshots/details.png" width="240" alt="Character detail screen"> | <img src="Screenshots/episodes.png" width="240" alt="Episodes for a character"> |

These screenshots use the app's sample data mode, with invented people and drawn avatars. To use it, add `-UseSampleData` to the scheme's launch arguments.

## Features

- Character list that loads more as you scroll, without duplicates
- Search by name and filter by status across every character in the API
- Sort by name
- Pull to refresh
- Character details with species, gender, origin, location and episodes
- Separate loading and error states for the first load, the next page, refresh and episodes, each with a retry
- Characters saved with SwiftData and shown, with a notice, when the server cannot be reached
- Image downsampling and caching

## Architecture

The app uses MVVM with a repository layer. View models depend on repository protocols, so they can be tested without a network or a database.

```
View  ->  ViewModel  ->  Repository  ->  APIClient (network)
                                     ->  CharactersLocalStore (SwiftData)
```

- **Views** show state and pass user actions on.
- **View models** are `@MainActor` and `@Observable`. They own loading, errors, pagination, search, filter and sort.
- **Repositories** fetch from the API and save characters locally.
- **APIClient** wraps `URLSession` with async/await and typed errors.

```
RickAndMorty/
├── App/                 # Entry point and dependency setup
├── Core/
│   ├── Networking/      # APIClient, APIConstants, APIError
│   └── Persistence/     # CachedCharacter, CharactersLocalStore
├── Domain/
│   ├── Models/          # Character, CharacterQuery, CharactersPage, CharacterStatus, Episode
│   └── Repositories/    # Protocols and implementations
├── SampleData/          # Debug-only sample people for screenshots
├── Features/
│   ├── CharacterList/   # List screen, view model and row
│   └── CharacterDetail/ # Detail screen and view model
└── Resources/           # Assets
RickAndMortyTests/       # Unit tests and mocks
```

### Design choices

- One `Character` model is used across layers. Separate network and domain models would add code without a benefit at this size.
- Search and filter are sent to the API, so results are not limited to the pages already on screen.
- Pagination follows the `next` URL returned by the API instead of building page numbers in the app.
- Dependencies are passed through initializers, with no dependency injection library.

## Technologies

| Area | Used |
| --- | --- |
| Language | Swift 6 language mode in the app target |
| Interface | SwiftUI, NavigationStack |
| State | Observation (`@Observable`) |
| Networking | URLSession, async/await, Codable |
| Storage | SwiftData |
| Images | [Kingfisher](https://github.com/onevcat/Kingfisher) 8.14.0, through Swift Package Manager |
| Tests | Swift Testing |

## Setup

Requirements: iOS 18.6 or later, and Xcode 27.

1. Clone the repository:
   ```
   git clone https://github.com/ashrafessam/RickAndMorty.git
   ```
2. Open `RickAndMorty.xcodeproj`. Kingfisher downloads automatically.
3. Choose the `RickAndMorty` scheme and a simulator.
4. Press `Cmd + R` to run, or `Cmd + U` to run the tests.

No API key is needed. To run on a physical iPhone, select your own team under Signing & Capabilities.

## Tests

Unit tests cover:

- The API client: valid data, a server error and invalid JSON
- The character list: first load, refresh, pagination, duplicate removal, and the offline fallback
- Search and filter requests, searches with no matches, and searching saved characters
- Saving characters, and continuing when saving fails
- What the user sees when a request fails, with and without saved characters

## Known limitations

- Sorting covers the characters loaded so far, because the API has no sort option.
- Episode details are not saved, so they need a connection.
- The detail screen does not have tests yet.

## Credits

Data and images come from the [Rick and Morty API](https://rickandmortyapi.com). This is an unofficial sample project. Rick and Morty names and artwork belong to their respective owners.
