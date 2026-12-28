import CryptoKit
import Foundation
import Security

/// Encrypts a player's weeks for their approved friends (docs/COMMUNITY.md). The public database is readable by anyone
/// who knows it, so it only ever holds the box and, for each friend, the box's key encrypted to that friend. Every save
/// makes a new key: whoever is no longer a friend cannot open what comes next.
enum FriendSeal {
    struct Sealed {
        var box: Data
        /// One per friend, without saying whose it is.
        var keys: [Data]
    }

    private static let suite = HPKE.Ciphersuite.Curve25519_SHA256_ChachaPoly
    private static let encapsulatedLength = 32

    /// Ties the box to the player it belongs to, so nobody can pass it off as their own.
    private static func context(_ owner: UUID) -> Data {
        Data("footballbuddy.friendweeks.1.\(owner.uuidString)".utf8)
    }

    /// `friends` are public keys from the friends' profiles. One that is damaged is left out and the others still get theirs.
    static func seal(_ content: Data, from owner: UUID, for friends: [Data]) throws -> Sealed {
        let key = SymmetricKey(size: .bits256)
        let bound = context(owner)
        guard let box = try AES.GCM.seal(content, using: key, authenticating: bound).combined else { throw CryptoKitError.incorrectParameterSize }
        let raw = key.withUnsafeBytes { Data($0) }
        let keys = friends.compactMap { friend -> Data? in
            guard let publicKey = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: friend),
                  var sender = try? HPKE.Sender(recipientKey: publicKey, ciphersuite: suite, info: bound),
                  let wrapped = try? sender.seal(raw) else { return nil }
            return sender.encapsulatedKey + wrapped
        }
        return Sealed(box: box, keys: keys)
    }

    /// `nil` when none of the keys is for `reader`.
    static func open(_ sealed: Sealed, from owner: UUID, with reader: Curve25519.KeyAgreement.PrivateKey) -> Data? {
        let bound = context(owner)
        for wrapped in sealed.keys where wrapped.count > encapsulatedLength {
            guard var recipient = try? HPKE.Recipient(privateKey: reader, ciphersuite: suite, info: bound,
                                                      encapsulatedKey: Data(wrapped.prefix(encapsulatedLength))),
                  let raw = try? recipient.open(Data(wrapped.dropFirst(encapsulatedLength))),
                  let box = try? AES.GCM.SealedBox(combined: sealed.box),
                  let content = try? AES.GCM.open(box, using: SymmetricKey(data: raw), authenticating: bound) else { continue }
            return content
        }
        return nil
    }
}

/// The player's own key, only in this iPhone's keychain. A lost one is replaced: the profile then carries the new public
/// key, and friends encrypt to it the next time their app shares.
enum FriendKeychain {
    struct Failure: Error {
        let status: OSStatus
    }

    private static let item: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "app.footballbuddy.player.community",
        kSecAttrAccount: "friend-key",
    ]

    static func key() throws -> Curve25519.KeyAgreement.PrivateKey {
        if let stored = try read() { return stored }
        let fresh = Curve25519.KeyAgreement.PrivateKey()
        var add = item
        // Weeks are also sent when a session arrives while the phone is locked.
        add[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        add[kSecValueData] = fresh.rawRepresentation
        let status = SecItemAdd(add as CFDictionary, nil)
        if status == errSecDuplicateItem, let stored = try read() { return stored }
        guard status == errSecSuccess else { throw Failure(status: status) }
        return fresh
    }

    static func delete() {
        SecItemDelete(item as CFDictionary)
    }

    /// An item that is there but cannot be read now is a failure, never a reason for a new key.
    private static func read() throws -> Curve25519.KeyAgreement.PrivateKey? {
        var query = item
        query[kSecReturnData] = true
        var found: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &found)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = found as? Data else { throw Failure(status: status) }
        return try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: data)
    }
}
