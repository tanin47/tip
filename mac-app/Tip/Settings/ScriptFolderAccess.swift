import Foundation
import OSLog

/// Write access to the script folder, which the sandbox only gives when the user picks the folder in an open panel.
///
/// That access lasts until the app quits, so Tip saves a security-scoped bookmark of the folder and uses it to get
/// access back after a relaunch. Tip keeps the access until it quits.
enum ScriptFolderAccess {

    private static let bookmarkKey = "scriptFolderBookmark"
    private static let logger = Logger(subsystem: "tanin.tip", category: "ScriptFolderAccess")
    private static let lock = NSLock()
    /// The folder Tip is accessing, from the open panel or the bookmark.
    private static var accessedURL: URL?

    /// Whether Tip can write into the script folder. Gets access back from the saved bookmark if it hasn't yet.
    static var hasAccess: Bool {
        lock.lock()
        defer { lock.unlock() }
        restoreIfNeeded()
        return accessedURL != nil
    }

    /// Keeps the access the user gave by picking the folder in an open panel, now and after a relaunch.
    static func grant(_ url: URL) {
        lock.lock()
        defer { lock.unlock() }

        if accessedURL == nil {
            if url.startAccessingSecurityScopedResource() {
                accessedURL = url
            } else {
                logger.error("Cannot access \(url.path, privacy: .public)")
            }
        }

        do {
            let bookmark = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
        } catch {
            logger.error("Cannot save the bookmark of \(url.path, privacy: .public): \(error, privacy: .public)")
        }
    }

    private static func restoreIfNeeded() {
        guard accessedURL == nil, let bookmark = UserDefaults.standard.data(forKey: bookmarkKey) else { return }

        var isStale = false
        let url: URL
        do {
            url = try URL(
                resolvingBookmarkData: bookmark,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
        } catch {
            logger.error("Cannot resolve the script folder's bookmark: \(error, privacy: .public)")
            UserDefaults.standard.removeObject(forKey: bookmarkKey)
            return
        }

        guard url.startAccessingSecurityScopedResource() else {
            logger.error("Cannot access \(url.path, privacy: .public) from its bookmark")
            return
        }
        accessedURL = url

        if isStale, let fresh = try? url.bookmarkData(options: .withSecurityScope) {
            UserDefaults.standard.set(fresh, forKey: bookmarkKey)
        }
    }
}
