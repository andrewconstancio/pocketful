import Foundation

enum ChallengeArea: String, CaseIterable, Identifiable, Codable {
    case overthinking
    case findingMotivation
    case balancingWorkAndLife
    case feelingDisconnected
    case managingAnxietyOrStress
    case beingHardOnMyself
    case tooMuchScreenTime
    case gettingEnoughRest

    var id: Self { self }
    
    var title: String {
        switch self {
        case .overthinking:
            "Overthinking"
        case .findingMotivation:
            "Finding motivation"
        case .balancingWorkAndLife:
            "Balancing work and life"
        case .feelingDisconnected:
            "Feeling disconnected"
        case .managingAnxietyOrStress:
            "Managing anxiety or stress"
        case .beingHardOnMyself:
            "Being hard on myself"
        case .tooMuchScreenTime:
            "Too much screen time"
        case .gettingEnoughRest:
            "Getting enough rest"
        }
    }
}
