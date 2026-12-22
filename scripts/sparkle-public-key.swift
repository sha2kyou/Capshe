import CryptoKit
import Foundation

// Sparkle's generate_keys exports a base64-encoded Ed25519 seed. Read it
// from stdin so it never appears in a build argument or in the app bundle.
guard let line = readLine(), let seed = Data(base64Encoded: line), seed.count == 32 else {
    FileHandle.standardError.write(Data("Expected a base64-encoded Sparkle 2 signing key\n".utf8))
    exit(1)
}
let key = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
print(key.publicKey.rawRepresentation.base64EncodedString())
