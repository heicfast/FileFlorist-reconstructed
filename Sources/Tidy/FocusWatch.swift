import SwiftUI
import Intents

// Tidy/FocusWatch.swift — watches Focus / Do Not Disturb, so sorting stays quiet while you work

/// Reading the system's Focus status (the same one Do Not Disturb lives in).
enum FocusWatch {

    /// The last answer we saw, for places that only need a rough guess.
    static var focused = false

    /// Is a Focus (or Do Not Disturb) on right now? Only true if we're allowed to know.
    static var isOn: Bool {
        INFocusStatusCenter.default.authorizationStatus == .authorized
            && (INFocusStatusCenter.default.focusStatus?.isFocused == true)
    }

    /// Should the app keep quiet — pop-ups, sounds — for now?
    /// While a Focus is on: no pop-ups at the notch and no sounds; sorting goes on.
    static func quiet(_ model: AppModel) -> Bool {
        model.quietDuringFocus && isOn
    }

    /// Ask to watch Focus status. The answer comes back in the
    /// INFocusStatusAuthorizationStatus callback; `isOn` reads it live from then on.
    static func ask() {
        INFocusStatusCenter.default.requestAuthorization { (_ status: INFocusStatusAuthorizationStatus) in
            focused = status == .authorized && (INFocusStatusCenter.default.focusStatus?.isFocused == true)
        }
    }
}
