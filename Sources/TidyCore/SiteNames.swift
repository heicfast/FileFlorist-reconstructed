import Foundation

// TidyCore/SiteNames.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols + LC_DYLD_EXPORTS_TRIE

/// The sites a file came from, by the host in its address, and what a host is
/// called when it isn't one of them.
public enum SiteNames {
    /// Domains and what users call them. Evidence: the static's outlined array
    /// 0x100746b30 (`…SiteNamesO6known_WZ`-style once-init object, 38 pairs of
    /// (domain: String, name: String), capacity 76); the once-initializer itself
    /// was constant-folded away.
    static let known: [(domain: String, name: String)] = [
        ("instagram.com", "Instagram"), ("cdninstagram.com", "Instagram"),
        ("facebook.com", "Facebook"), ("fbcdn.net", "Facebook"),
        ("x.com", "X"), ("twitter.com", "X"), ("twimg.com", "X"),
        ("youtube.com", "YouTube"), ("googlevideo.com", "YouTube"), ("youtu.be", "YouTube"),
        ("tiktok.com", "TikTok"), ("tiktokcdn.com", "TikTok"),
        ("whatsapp.com", "WhatsApp"), ("whatsapp.net", "WhatsApp"),
        ("linkedin.com", "LinkedIn"), ("licdn.com", "LinkedIn"),
        ("reddit.com", "Reddit"), ("redd.it", "Reddit"),
        ("telegram.org", "Telegram"), ("t.me", "Telegram"),
        ("snapchat.com", "Snapchat"),
        ("pinterest.com", "Pinterest"), ("pinimg.com", "Pinterest"),
        ("vimeo.com", "Vimeo"), ("loom.com", "Loom"),
        ("mail.google.com", "Gmail"), ("drive.google.com", "Google Drive"),
        ("docs.google.com", "Google Docs"),
        ("dropbox.com", "Dropbox"), ("slack.com", "Slack"),
        ("discord.com", "Discord"), ("discordapp.net", "Discord"),
        ("notion.so", "Notion"), ("figma.com", "Figma"), ("canva.com", "Canva"),
        ("github.com", "GitHub"), ("chatgpt.com", "ChatGPT"), ("claude.ai", "Claude"),
    ]

    /// Names that are shown for the commoner places first. Evidence: the static's
    /// outlined array 0x100747010 (`…SiteNamesO5shown_WZTv_r`, 14 pairs, capacity 28).
    static let shown: [(domain: String, name: String)] = [
        ("drive.usercontent.google.com", "Google Drive"), ("googleusercontent.com", "Google"),
        ("photos.google.com", "Google Photos"), ("icloud.com", "iCloud"), ("apple.com", "Apple"),
        ("amazon.com", "Amazon"), ("amazon.in", "Amazon"), ("bolt.new", "Bolt"),
        ("webcontainer-api.io", "Bolt"), ("stackblitz.io", "StackBlitz"), ("vercel.app", "Vercel"),
        ("wetransfer.com", "WeTransfer"), ("onedrive.live.com", "OneDrive"), ("sharepoint.com", "SharePoint"),
    ]

    /// A site named anywhere in a file's origins (the places a download or share
    /// came from). Evidence: static TidyCore.SiteNames.site(from: [Swift.String]) ->
    /// String? 0x10059327c (specialization <Arg[1] = Dead>; only that one survived):
    /// an outer loop over the pieces, each lowercased (0x1005932d0), an inner loop
    /// of 38 (w27 = 0x26) over `known` starting at 0x100746b50: lower == domain or
    /// hasSuffix("." + domain) (String.append of the "." small string onto the
    /// domain, then hasSuffix) -> the name; nothing -> nil. Called with
    /// FileFacts.origins from BasicNamer.describe (0x100363d70) and pictureTitle
    /// (0x1003657e8) and from ModelJudge.lines (0x1004ee378).
    static func site(from pieces: [String]) -> String? {
        for piece in pieces {
            let lower = piece.lowercased()
            for (domain, name) in known {
                if lower == domain || lower.hasSuffix("." + domain) { return name }
            }
        }
        return nil
    }

    /// What a host is called: its site's name, else its last two labels (three
    /// behind a second-level label such as "co.uk"). Evidence: static
    /// TidyCore.SiteNames.name(ofHost:) 0x100593278 -> specialization
    /// 0x100593400: host.lowercased(); a copy of `shown` (its outlined array
    /// 0x100747010) grown with Array.append(contentsOf:) of `known`'s array
    /// (0x100746b30; specialization 0x10036f248) — i.e. shown + known — and the
    /// same two tests per pair -> the name; else split(separator: ".")
    /// (0x1003b42a4), under three labels -> the host itself; the last label's
    /// count == 2 and the one before it in the 7-element literal 0x1007471f0
    /// (["co", "com", "org", "net", "ac", "gov", "edu"], Sequence.contains) ->
    /// suffix(3) else suffix(2), joined(separator: ".").
    public static func name(ofHost host: String) -> String {
        let lower = host.lowercased()
        for (domain, name) in shown + known {
            if lower == domain || lower.hasSuffix("." + domain) { return name }
        }
        let parts = lower.split(separator: ".")
        if parts.count < 3 { return lower }
        let keep = parts[parts.count - 1].count == 2
            && ["co", "com", "org", "net", "ac", "gov", "edu"].contains(String(parts[parts.count - 2])) ? 3 : 2
        return parts.suffix(keep).joined(separator: ".")
    }
}
