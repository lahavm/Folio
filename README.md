# Folio

A minimalist, bilingual (Hebrew RTL & English LTR) macOS RSS reader crafted like a classic print newspaper — local-first, zero accounts, and distraction-free.

[Folio.app/Contents/Resources/FolioLogo.png]

## Features

- **Bilingual Editorial Typography:** Automatic per-article and per-paragraph RTL/LTR direction detection with dedicated English and Hebrew font pickers.
- **6 Editorial Themes & Paper Grain:** Newsprint, Night Edition, Sepia, Nord, Catppuccin, and Dracula, with an adjustable animated paper grain overlay.
- **On-Device AI Summarization (`a`):** Uses Apple's built-in `NaturalLanguage` framework locally on your Mac to extract key takeaways at the top of any story—free, offline, and private.
- **Clutter-Free Full Text:** Automatically fetches and cleans full articles on selection, stripping ads, navbars, and popups.
- **20+ Built-in Publications:** Curated Israel News (ynet, N12, Israel Hayom, mako, Haaretz, Walla, Times of Israel), World News (NYT, The Guardian, The Economist, BBC News, The Atlantic), and Tech & Business (Geektime, Globes, Ars Technica, The Verge, Hacker News, WIRED, MIT Tech Review, TechCrunch), plus custom RSS URLs and OPML import/export.
- **Topic Categories & Filtering:** Automatically sorts stories into Politics, Defense & Security, Economy & Business, Tech & Science, Sports, Culture & Lifestyle, World, and General News. Disable any category you don't want to read in Settings.
- **Editions & Organization:**
  - **Read Later (`l`):** Save stories for later; once opened and read in Read Later, they automatically clear from the list.
  - **Starred & Trash (`x`):** Trashed items stay in Trash for 7 days before automatic deletion.
  - **Trackpad Swipes:** Two-finger swipe left to Trash, swipe right for Read Later.
- **Focus & Read-Only Modes:** Collapse sidebars (`⇧⌘F`) or hide all pictures (`i`) for pure text focus.
- **Marker & Local Export:** Highlight passages in pastel dark yellow (`h`) and export any article to Markdown or HTML (`⌘S`).

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `j` / `k` | Next / Previous story |
| `Space` | Scroll down |
| `a` | AI Summarize current story |
| `m` | Toggle read / unread |
| `l` | Save / remove from Read Later |
| `h` | Highlight selected text or toggle Marker Mode |
| `i` | Toggle Read-Only Mode (hide all pictures) |
| `x` | Move story to Trash |
| `s` / `⌘S` | Save story to local folder |
| `⇧⌘F` | Toggle Focus Mode (collapse sidebars) |
| `⌘,` | Open Settings |
| `⌘?` | Open Folio Help |

## Download

Download the latest macOS app bundle from [Releases](https://github.com/lahavm/Folio/releases).

## Build from Source



<img width="2546" height="1417" alt="image" src="https://github.com/user-attachments/assets/c4d71e21-53e5-4ee2-9465-4f1a3e953209" />

Requires macOS 14.0+ and Swift 6+ (Xcode or Apple Command Line Tools).

```bash
git clone [https://github.com/lahavm/Folio.git](https://github.com/lahavm/Folio.git)
cd Folio
swift build -c release
```
