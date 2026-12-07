import Foundation

extension UserDefaults {
    /// Whether the on-device model may read what the user writes. On unless they turn it off in Profile.
    var personalizesWithUserText: Bool {
        object(forKey: Constants.DefaultsKeys.personalizeWithReflections) as? Bool ?? true
    }
}
