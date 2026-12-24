import AppCore
import SwiftUI

/// The competition, the team's trainings a week and the ambition (docs/research/LEVEL_AND_OFFSEASON.md §1.5), in
/// onboarding's club step and in Settings → Club. Stays on this iPhone; the community never sees it.
struct CompetitionLevelSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = TeamLevelStrings.current
        let settings = model.settings
        let estimate = settings.teamSessionsEstimate
        Section {
            if settings.country?.uppercased() == CzechCompetitions.country {
                Picker(s.competition, selection: Binding(
                    get: { model.settings.competitionTier },
                    set: { tier in model.updateClub { $0.setCzechTier(tier) } }
                )) {
                    Text(s.notSet).tag(Int?.none)
                    ForEach(CzechCompetitions.all) { competition in
                        Text(verbatim: "\(competition.tier). \(competition.name)").tag(Int?.some(competition.tier))
                    }
                }
                .pickerStyle(.navigationLink)
            } else {
                Picker(s.level, selection: Binding(
                    get: { model.settings.competitionLevel },
                    set: { level in model.updateClub { $0.competitionLevel = level } }
                )) {
                    Text(s.notSet).tag(CompetitionLevel?.none)
                    ForEach(CompetitionLevel.allCases) { level in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(level.title())
                            Text(s.levelExample(level)).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .tag(CompetitionLevel?.some(level))
                    }
                }
                .pickerStyle(.navigationLink)
            }
            if estimate.source == .schedule {
                LabeledContent(s.trainingsQuestion, value: s.timesAWeek(estimate.count))
            } else {
                Stepper(value: Binding(
                    get: { model.settings.teamPerWeek },
                    set: { value in model.updateClub { $0.teamTrainingsPerWeek = value } }
                ), in: LevelDefaults.teamSessionsRange) {
                    LabeledContent(s.trainingsQuestion, value: s.timesAWeek(estimate.count))
                }
                .accessibilityIdentifier("club.teamTrainings")
                .accessibilityIdentifier("club.trainings")
                if estimate.source == .answer {
                    Button(s.useEstimate) { model.updateClub { $0.teamTrainingsPerWeek = nil } }
                }
            }
            Picker(s.ambition, selection: Binding(
                get: { model.settings.ambition },
                set: { value in model.updateClub { $0.ambition = value } }
            )) {
                ForEach(LevelAmbition.allCases) { ambition in
                    Text(ambition.title()).tag(ambition)
                }
            }
        } header: {
            Text(s.header)
        } footer: {
            Text(verbatim: settings.levelNote() + " " + settings.ambition.detail())
        }
    }
}
