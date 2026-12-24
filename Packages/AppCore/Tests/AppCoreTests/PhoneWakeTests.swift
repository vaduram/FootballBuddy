import Foundation
import Testing
@testable import AppCore

struct PhoneWakeTests {
    @Test func `the wake message is recognised and nothing else is`() {
        #expect(PhoneWake.isWake(PhoneWake.message))
        #expect(!PhoneWake.isWake([:]))
        #expect(!PhoneWake.isWake(["wake": false]))
        #expect(PropertyListSerialization.propertyList(PhoneWake.message, isValidFor: .binary))
    }

    @Test func `a launch in the background keeps what the watch was sent last`() {
        let fresh: [String: Any] = ["settings": 2], last: [String: Any] = ["settings": 1, "readiness": 5]
        #expect(PhoneWake.contextBase(opened: false, fresh: fresh, last: last)["settings"] as? Int == 1)
        #expect(PhoneWake.contextBase(opened: false, fresh: fresh, last: last)["readiness"] as? Int == 5)
        #expect(PhoneWake.contextBase(opened: true, fresh: fresh, last: last)["settings"] as? Int == 2)
        #expect(PhoneWake.contextBase(opened: true, fresh: fresh, last: last)["readiness"] == nil)
    }
}
