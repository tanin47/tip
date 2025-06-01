import Cocoa
import CryptoKit

let email = "someemail@something"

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

    // public key in the client
    static let publicKey = try! P256.Signing.PublicKey(
        pemRepresentation: """
            -----BEGIN PUBLIC KEY-----
            MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEFOFv3A3EBP7KSoZK5c8Bcxyp3C4g
            ek3gYEG5vafZOAIDRTFTG1RIG+AzbyNIavFL4fTBOrKrRTlPwvBqChPhUA==
            -----END PUBLIC KEY-----
            """
    )
}

print(KeyConstants.privateKey)

let messageDigest = SHA256.hash(data: email.data(using: .utf8)!)
let signature = try! KeyConstants.privateKey.signature(for: messageDigest)
let code = signature.derRepresentation.base64EncodedString()
print("Below is the key:\n")
print(code, terminator: "")
print("\n")

// Test
if let discountKeyInBase64 = Data(base64Encoded: code, options: .ignoreUnknownCharacters) {
    if let signature = try? P256.Signing.ECDSASignature(derRepresentation: discountKeyInBase64) {
        if KeyConstants.publicKey.isValidSignature(signature, for: messageDigest) {
            print("--Validate success")
        } else {
            print("--Validate failure")
        }
    } else {
        print("Error generate signature")
    }
} else {
    print("Error base64Encoded")
}
