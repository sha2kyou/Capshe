import CryptoKit
import Foundation

// Sparkle's generate_keys exports a base64-encoded Ed25519 seed. Read it
// from stdin so it never appears in a build argument or in the app bundle.
guard let line = readLine(), let seed = Data(base64Encoded: line), seed.count == 32 else {
    FileHandle.standardError.write(Data("Expected a Sparkle 2 signing key from scripts/setup-sparkle.sh\n".utf8))
    exit(1)
}
let key = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
print(key.publicKey.rawRepresentation.base64EncodedString())
