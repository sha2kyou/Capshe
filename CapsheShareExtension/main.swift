import Foundation

#if !arch(arm64)
#error("Capshe Share Extension requires Apple silicon (arm64)")
#endif

@_silgen_name("NSExtensionMain")
private func NSExtensionMain(
    _ argc: Int32,
    _ argv: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>
) -> Int32

_ = NSExtensionMain(CommandLine.argc, CommandLine.unsafeArgv)
