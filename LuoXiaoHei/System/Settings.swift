import CoreGraphics
import Foundation

final class Settings {
    private static let numberKeys: [String: WritableKeyPath<PetConfiguration, CGFloat>] = [
        "petSize": \.petSize,
        "walkSpeed": \.walkSpeed,
        "activity": \.activity,
        "gravity": \.gravity,
    ]
    private static let toggleKeys: [String: WritableKeyPath<PetConfiguration, Bool>] = [
        "typingReactive": \.typingReactive,
        "mouseInteractive": \.mouseInteractive,
        "heixiuEnabled": \.heixiuEnabled,
        "autoSleep": \.autoSleep,
        "whiteHair": \.whiteHair,
    ]

    private let defaults: UserDefaults
    var onChange: ((PetConfiguration) -> Void)?
    var configuration: PetConfiguration {
        didSet {
            guard configuration != oldValue else { return }
            for (key, path) in Self.numberKeys where configuration[keyPath: path] != oldValue[keyPath: path] {
                defaults.set(Double(configuration[keyPath: path]), forKey: key)
            }
            for (key, path) in Self.toggleKeys where configuration[keyPath: path] != oldValue[keyPath: path] {
                defaults.set(configuration[keyPath: path], forKey: key)
            }
            onChange?(configuration)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var initial = PetConfiguration()
        for (key, path) in Self.numberKeys where defaults.object(forKey: key) != nil {
            initial[keyPath: path] = CGFloat(defaults.double(forKey: key))
        }
        for (key, path) in Self.toggleKeys where defaults.object(forKey: key) != nil {
            initial[keyPath: path] = defaults.bool(forKey: key)
        }
        configuration = initial
    }

    func resetToDefaults() { configuration = PetConfiguration() }
}
