import CryptoKit
import XCTest

/// The encryption of friends' weeks: approved friends open the box, nobody else does.
final class FriendSealTests: XCTestCase {
    private let owner = UUID()
    private let content = Data("weeks".utf8)

    func testEveryFriendOpensTheBoxAndAStrangerDoesNot() throws {
        let anna = Curve25519.KeyAgreement.PrivateKey()
        let bara = Curve25519.KeyAgreement.PrivateKey()
        let sealed = try FriendSeal.seal(content, from: owner, for: [anna.publicKey.rawRepresentation, bara.publicKey.rawRepresentation])
        XCTAssertEqual(FriendSeal.open(sealed, from: owner, with: anna), content)
        XCTAssertEqual(FriendSeal.open(sealed, from: owner, with: bara), content)
        XCTAssertNil(FriendSeal.open(sealed, from: owner, with: Curve25519.KeyAgreement.PrivateKey()))
        XCTAssertNil(sealed.box.range(of: content))
    }

    func testARemovedFriendCannotOpenTheNextBox() throws {
        let removed = Curve25519.KeyAgreement.PrivateKey()
        let kept = Curve25519.KeyAgreement.PrivateKey()
        let first = try FriendSeal.seal(content, from: owner, for: [removed.publicKey.rawRepresentation, kept.publicKey.rawRepresentation])
        let next = try FriendSeal.seal(content, from: owner, for: [kept.publicKey.rawRepresentation])
        XCTAssertNil(FriendSeal.open(next, from: owner, with: removed))
        // Nor with the key they had for the earlier one.
        XCTAssertNil(FriendSeal.open(FriendSeal.Sealed(box: next.box, keys: first.keys), from: owner, with: removed))
        XCTAssertEqual(FriendSeal.open(next, from: owner, with: kept), content)
    }

    func testABoxUnderAnotherPlayersNameDoesNotOpen() throws {
        let friend = Curve25519.KeyAgreement.PrivateKey()
        let sealed = try FriendSeal.seal(content, from: owner, for: [friend.publicKey.rawRepresentation])
        XCTAssertNil(FriendSeal.open(sealed, from: UUID(), with: friend))
    }

    func testADamagedFriendKeyDoesNotStopTheOthers() throws {
        let friend = Curve25519.KeyAgreement.PrivateKey()
        let sealed = try FriendSeal.seal(content, from: owner, for: [Data([1, 2, 3]), Data(count: 32), friend.publicKey.rawRepresentation])
        XCTAssertEqual(FriendSeal.open(sealed, from: owner, with: friend), content)
        XCTAssertNil(FriendSeal.open(FriendSeal.Sealed(box: Data([0]), keys: [Data(), Data([9])]), from: owner, with: friend))
    }
}
