import SwiftUI

struct HomeView: View {
    
    /// Kept so the add-insight sheet can build its view model.
    private let dependencies: AppDependencies
    
    /// The apps session store.
    @Environment(SessionStore.self) private var session
    
    /// App navigation, which holds the onboarding flow's path.
    @Environment(AppRouter.self) private var router
    
    /// The home view model.
    @State private var homeViewModel: HomeViewModel

    /// Whether the "add your own insight" sheet is showing.
    @State private var isAddingInsight = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _homeViewModel = State(initialValue: dependencies.makeHomeViewModel())
    }
    
    var body: some View {
        ScrollView {
            VStack {
                header
                Spacer().frame(height: 20)

                // Also swaps in while a new thought is written, so the new one types out fresh.
                if homeViewModel.hasLoadedTodaysThought && !homeViewModel.isWritingNewThought {
                    TodaysThoughtView(homeViewModel: homeViewModel)
                        .dashedOutline()
                } else {
                    HomeSectionSkeletonView(height: 295)
                        .dashedOutline()
                }

                if !homeViewModel.hasLoadedReflectionActivity {
                    HomeSectionSkeletonView(height: 135)
                        .dashedOutline()
                        .padding(.top, 12)
                } else if let savedInsight = homeViewModel.insightToRevisit {
                    RevisitInsightView(
                        savedInsight: savedInsight,
                        lastReflectedAt: homeViewModel.reflectionActivity[savedInsight.id]?.lastReflectedAt
                    )
                    .dashedOutline()
                    .padding(.top, 12)
                }

                Group {
                    if homeViewModel.hasLoadedInsights {
                        InsightsListView(
                            insights: homeViewModel.insights,
                            reflectionActivity: homeViewModel.reflectionActivity
                        ) {
                            HapticManager.shared.triggerImpact()
                            isAddingInsight = true
                        }
                    } else {
                        HomeSectionSkeletonView(height: 360)
                    }
                }
                .dashedOutline()
                .padding(.top, 12)

                Group {
                    if let streak = homeViewModel.currentStreak {
                        WeekActivityView(
                            days: homeViewModel.daysThisWeek,
                            activeDays: homeViewModel.activeDays,
                            streak: streak
                        )
                    } else {
                        HomeSectionSkeletonView(height: 116)
                    }
                }
                .dashedOutline()
                .padding(.top, 12)

                HStack(spacing: 12) {
                    Group {
                        if homeViewModel.hasLoadedReflectionActivity && homeViewModel.hasLoadedWaterPoints {
                            TreeProgressCardView(
                                reflectionCount: homeViewModel.totalReflectionCount,
                                waterPoints: homeViewModel.waterPoints
                            )
                        } else {
                            HomeSectionSkeletonView(height: 160)
                        }
                    }
                    .dashedOutline()

                    Group {
                        if homeViewModel.hasLoadedJournal {
                            LatestJournalEntryView(entry: homeViewModel.latestJournalEntry)
                        } else {
                            HomeSectionSkeletonView(height: 160)
                        }
                    }
                    .dashedOutline()
                }
                // Lets both cards stretch to the taller one's height.
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding()
        }
        .scrollIndicators(.hidden)
        .background {
            HomeBackgroundView()
                .ignoresSafeArea()
        }
        .background(.appBackground)
        .appAlert(alert: $homeViewModel.activeAlert)
        .sheet(isPresented: $isAddingInsight) {
            AddInsightView(viewModel: dependencies.makeAddInsightViewModel(
                existingInsights: homeViewModel.insights,
                onInsightSaved: homeViewModel.appendInsight
            ))
        }
        .task {
            await session.loadUserName()
        }
        .task(id: homeViewModel.hasLoadedInsights) {
            await homeViewModel.loadTodaysThought()
        }
        // Rechecks the bookmark whenever a different thought shows.
        .task(id: homeViewModel.todaysThought?.thought) {
            await homeViewModel.loadTodaysThoughtSavedState()
        }
        .onAppear {
            Task {
                // Picks up a thought removed on the saved thoughts screen.
                await homeViewModel.loadTodaysThoughtSavedState()
                await homeViewModel.loadInsights()
                await homeViewModel.loadReflectionActivity()
                await homeViewModel.loadJournalEntries()
                await homeViewModel.loadWaterPoints()
            }
        }
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Pocketful")
                .foregroundStyle(.textPrimary)
                .font(FontManager.CormorantGaramond.bold.font(size: 32))
            
            VStack(spacing: 8) {
                Text(Date.now.formatted(date: .long, time: .omitted))
                    .foregroundStyle(.textPrimary.opacity(0.7))
                    .font(.system(size: 14))
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let name = session.userName {
                    Text("\(timeOfDayGreeting) \(name)")
                        .foregroundStyle(.textPrimary)
                        .font(FontManager.CormorantGaramond.medium.font(size: 32))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
    
    /// "Good morning" before noon, "Good afternoon" until 5pm, "Good evening" after that.
    private var timeOfDayGreeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "Good morning,"
        case 12..<17: return "Good afternoon,"
        default: return "Good evening,"
        }
    }
}

#Preview {
    let dependencies = AppDependencies(authService: PreviewAuthService(), userService: PreviewUserService(), insightsService: PreviewInsightsService(), dailyThoughtService: PreviewDailyThoughtService())
    HomeView(dependencies: dependencies)
        .environment(
            SessionStore(
                authService: PreviewAuthService(),
                userService: PreviewUserService()
            )
        )
}
