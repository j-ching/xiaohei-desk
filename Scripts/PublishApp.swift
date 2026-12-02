import Darwin

let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    fputs("Usage: PublishApp.swift <staged-app> <destination>\n", stderr)
    exit(64)
}

let staged = arguments[1]
let destination = arguments[2]

// Both paths are on the build volume. Swapping keeps a complete bundle at the destination.
if renamex_np(staged, destination, UInt32(RENAME_SWAP)) == 0 { exit(0) }
if errno == ENOENT {
    if renamex_np(staged, destination, UInt32(RENAME_EXCL)) == 0 { exit(0) }
    // A concurrent build may have published the first bundle after the swap attempt.
    if errno == EEXIST, renamex_np(staged, destination, UInt32(RENAME_SWAP)) == 0 { exit(0) }
}

perror("Could not publish the app bundle")
exit(1)
