// What this platform's window gives the app, and what it does not. macOS hides
// the titlebar and overlays the traffic lights on a strip the rail reserves,
// owns a menu bar, and is the only platform the updater publishes builds for;
// every other platform keeps its own decorations, has no menu bar, and updates
// by rebuilding. Named for the capability rather than the OS, because that is
// what each caller actually asks about.
//
// The webview's user agent is the source, because it is the only answer
// available synchronously, before the first paint that depends on it.
const mac = /Mac OS X|Macintosh/.test(navigator.userAgent);

export const overlaidTitlebar = mac;
export const publishedUpdates = mac;
export const keyStore = mac ? "macOS Keychain" : "your login keyring, or a file only you can read";
