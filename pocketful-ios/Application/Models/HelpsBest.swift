import Foundation

enum HelpsBest: String, CaseIterable, Identifiable, Codable {
    case timeInNature
    case exerciseOrMovement
    case goodSleep
    case timeWithFriendsAndFamily
    case music
    case creativeHobbies
    case quietTimeAndReflection
    case reading
    case timeWithPets

    var id: Self { self }

    var title: String {
        switch self {
        case .timeInNature:
            "Time in nature"
        case .exerciseOrMovement:
            "Exercise or movement"
        case .goodSleep:
            "Good sleep"
        case .timeWithFriendsAndFamily:
            "Time with friends and family"
        case .music:
            "Music"
        case .creativeHobbies:
            "Creative hobbies"
        case .quietTimeAndReflection:
            "Quiet time and reflection"
        case .reading:
            "Reading"
        case .timeWithPets:
            "Time with pets"
        }
    }

    var iconName: String {
        switch self {
        case .timeInNature:
            "tree"
        case .exerciseOrMovement:
            "figure.run"
        case .goodSleep:
            "moon.zzz"
        case .timeWithFriendsAndFamily:
            "person.2"
        case .music:
            "music.note"
        case .creativeHobbies:
            "paintbrush"
        case .quietTimeAndReflection:
            "figure.mind.and.body"
        case .reading:
            "book"
        case .timeWithPets:
            "pawprint"
        }
    }
}
