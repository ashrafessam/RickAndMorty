//
//  CharactersView.swift
//  RickAndMorty
//
//  Created by Ashraf on 19/10/2026.
//


import SwiftUI
import SwiftData

struct CharactersView: View {
    @State private var viewModel: CharactersViewModel
    
    private let episodesRepository: any EpisodesRepository
    
    init(repository: any CharactersRepository,episodesRepository: any EpisodesRepository) {
        _viewModel = State(initialValue: CharactersViewModel(repository: repository))
        self.episodesRepository = episodesRepository
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading || !viewModel.hasLoaded {
                    ProgressView("Loading characters...")
                } else if let errorMessage = viewModel.errorMessage {
                    ContentUnavailableView {
                        Label(
                            "Something went wrong",
                            systemImage: "exclamationmark.triangle"
                        )
                    } description: {
                        Text(errorMessage)
                    } actions: {
                        Button("Retry") {
                            Task {
                                await viewModel.fetchCharacters()
                            }
                        }
                    }
                } else if viewModel.characters.isEmpty {
                    ContentUnavailableView {
                        Label("No Characters Found", systemImage: "person.slash")
                    } description: {
                        Text(
                            viewModel.isShowingSavedCharacters
                                ? "Couldn't reach the server, and no saved characters match."
                                : "Try another name or status."
                        )
                    } actions: {
                        if viewModel.isShowingSavedCharacters {
                            Button("Try Again") {
                                Task {
                                    await viewModel.fetchCharacters()
                                }
                            }
                        }
                    }
                } else {
                    List {
                        if let notice = viewModel.noticeMessage {
                            Section {
                                VStack(alignment: .leading, spacing: 8) {
                                    Label(
                                        notice,
                                        systemImage: viewModel.isShowingSavedCharacters
                                            ? "wifi.slash"
                                            : "exclamationmark.triangle"
                                    )
                                    
                                    Button("Try Again") {
                                        Task {
                                            await viewModel.refreshCharacters()
                                        }
                                    }
                                }
                            }
                        }
                        
                        ForEach(viewModel.sortedCharacters) { character in
                            NavigationLink {
                                CharacterDetailView(
                                    character: character,
                                    repository: episodesRepository
                                )
                            } label: {
                                CharacterCell(character: character)
                            }
                            .buttonStyle(.plain)
                            .onAppear {
                                guard
                                    character.id == viewModel.sortedCharacters.last?.id,
                                    viewModel.nextPageURL != nil,
                                    !viewModel.isLoadingNextPage,
                                    viewModel.paginationErrorMessage == nil
                                        else {
                                    return
                                }
                                
                                Task {
                                    await viewModel.loadNextPage()
                                }
                            }
                        }
                        
                        if viewModel.isLoadingNextPage {
                            HStack {
                                Spacer()
                                ProgressView("Loading more characters...")
                                Spacer()
                            }
                        } else if let paginationError =
                                    viewModel.paginationErrorMessage {
                            VStack(spacing: 8) {
                                Text(paginationError)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                
                                Button("Retry Loading More") {
                                    Task {
                                        await viewModel.loadNextPage()
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                    }
                    .refreshable {
                        await viewModel.refreshCharacters()
                    }
                }
            }
            .navigationTitle("Characters")
            .searchable(
                text: $viewModel.searchText,
                prompt: "Search characters"
            )
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker(
                            "Sort by",
                            selection: $viewModel.selectedSort
                        ) {
                            ForEach(
                                CharactersViewModel.SortOption.allCases
                            ) { option in
                                Text(option.rawValue)
                                    .tag(option)
                            }
                        }
                    } label: {
                        Label("Sort", systemImage: "arrow.up.arrow.down")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker(
                            "Status",
                            selection: $viewModel.selectedStatus
                        ) {
                            ForEach(
                                CharactersViewModel.StatusFilter.allCases
                            ) { status in
                                Text(status.rawValue)
                                    .tag(status)
                            }
                        }
                    } label: {
                        Label(
                            "Filter",
                            systemImage: "line.3.horizontal.decrease.circle"
                        )
                    }
                }
            }
        }
        .task(id: viewModel.charactersURL) {
            await viewModel.loadCharactersIfNeeded()
        }
    }
}

#Preview {
    @Previewable @State var modelContext = ModelContext(
        try! ModelContainer(for: CachedCharacter.self)
    )
    
    let apiClient = APIClient()
    let localStore = CharactersLocalStore(modelContext: modelContext)
    
    let repository = CharactersRepositoryImpl(
        apiClient: apiClient,
        localStore: localStore
    )
    
    CharactersView(
        repository: repository,
        episodesRepository: EpisodesRepositoryImpl(
            apiClient: apiClient
        )
    )
}


