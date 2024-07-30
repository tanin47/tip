import Cocoa
import CryptoKit

let email = "foo@foo.com"

enum KeyConstants {
    static let privateKey = try! P256.Signing.PrivateKey(
        pemRepresentation: """
            -----BEGIN PRIVATE KEY-----
            MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQg0lBkQ2vDD+cjPUWt
            rEjAcQfr2jEC7mxJ6BI/09JmEqOhRANCAAQU4W/cDcQE/spKhkrlzwFzHKncLiB6
            TeBgQbm9p9k4AgNFMVMbVEgb4DNvI0hq8Uvh9ME6sqtFOU/C8GoKE+FQ
            -----END PRIVATE KEY-----
            """
    )
}

print(KeyConstants.privateKey)

let messageDigest = SHA256.hash(data: email.data(using: .utf8)!)
let signature = try! KeyConstants.privateKey.signature(for: messageDigest)
let code = signature.derRepresentation.base64EncodedString()
print(code, terminator: "")
