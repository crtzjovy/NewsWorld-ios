NEWSWORLD FOR iPHONE  (SwiftUI app, built for free by GitHub)
=============================================================

This is the iPhone version of your NewsWorld desktop program.
It has no server and no MySQL: the iPhone downloads the feeds itself and keeps
its archive on the phone.

WHAT IT HAS
- ~72 feeds: BBC, Al Jazeera, Guardian, DW, France 24, NPR, NYT, CNN, Sky, Google News,
  TechCrunch, WHO, NASA, allAfrica, Ugandan sites, Movies, Premier League, Forex
  (same list as the Windows version)
- Category chips with unread counts: All, Unread, Saved, World, Africa, Uganda, Business,
  Technology, Science, Health, Sports, Entertainment, Movies, Premier League, Forex
- Search, time filter (last hour / 6h / 24h / 7 days), pull down to refresh
- Thumbnails, NEW badge, unread/read, saved stories (kept offline)
- Tap a story: summary card, then "Read full story" opens it in the in-app browser
- Swipe right = read/unread, swipe left = save. Long-press = share / copy link
- Auto-refresh when you open the app (if the last refresh was over 15 min ago)
- Orange / indigo look like the Windows version

NOT included (needs a paid Apple account or a server): sign-in screen, background
push notifications, the sources editor. Say so if you want any of these added.

HOW TO GET IT ONTO YOUR iPHONE
------------------------------
Step 1 - Put the code on GitHub
  a) Create a free account at github.com and click "New repository" (name: NewsWorld,
     Private is fine). Do not tick any "add a README" boxes.
  b) On the new empty repository page click "uploading an existing file".
  c) Open the EXTRACTED folder on your computer, select EVERYTHING inside it
     (project.yml, NewsWorld folder, Config folder, .github folder, README.txt ...)
     and drag it into the browser. Click "Commit changes".
  d) Check that the repository shows a folder named ".github". If it is missing
     (some computers hide dot-folders): click "Add file" > "Create new file", type
        .github/workflows/build.yml
     as the name, paste the contents of the file build.yml.txt from this zip, and commit.

Step 2 - Let GitHub build it
  - Click the "Actions" tab. A run called "Build iPhone app" starts by itself
    (about 5-10 minutes). If it does not, open it and press "Run workflow".
  - When it turns green, open the run, scroll to "Artifacts" and download
    "NewsWorld-ipa". Unzip it - you get NewsWorld.ipa.
  - If it turns RED, open it, download the "build-log" artifact, and send me the last
    ~50 lines. I will fix the code.

Step 3 - Install the .ipa on the iPhone
  The .ipa is not signed by Apple, so it cannot be opened by just tapping it.
  Easiest free way (Windows or Mac):
    1. Install Sideloadly (sideloadly.io) and iTunes/Apple Devices app.
    2. Plug in the iPhone, open Sideloadly, drag NewsWorld.ipa in, enter your Apple ID,
       press Start.
    3. On the iPhone: Settings > General > VPN & Device Management > trust your Apple ID.
       On iOS 16+ also turn on Settings > Privacy & Security > Developer Mode.
  A free Apple ID makes the app expire after 7 days - just sideload again (AltStore can
  renew it automatically). With a paid Apple Developer account ($99/yr) you can use
  TestFlight / the App Store instead.

HOW IT IS BUILT (for developers)
  project.yml  -> XcodeGen creates NewsWorld.xcodeproj on the GitHub Mac runner
  .github/workflows/build.yml -> builds Release for iPhone without code signing and zips an .ipa
  NewsWorld/*.swift -> the app (iOS 16+, SwiftUI, no third-party packages)
  FeedSources.swift -> the feed list (edit to add or remove feeds)
