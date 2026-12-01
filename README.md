<p align="center"><img src="docs/icon.png" width="120" alt="Pare icon"></p>

<h1 align="center">Pare</h1>
<p align="center">A free, ad-free iPhone app to clean up your photo library by swiping.</p>

- Swipe **left** to add a photo to your delete list, **right** to keep it
- Review by month, newest first, or shuffled, with undo
- Review the delete list, then delete in one go (items go to Recently Deleted for 30 days)
- Tracks progress and space freed; plays videos; handles iCloud and Limited Access libraries
- No ads, no tracking, no accounts; optional In-App Purchase tips

**Links:** [Support](https://bshramin.github.io/pare/) · [Privacy Policy](https://bshramin.github.io/pare/privacy.html)

## Build

Requires Xcode 26+ and iOS 17+.

```bash
open Pare.xcodeproj
```

Set your team under **Signing & Capabilities**, choose a device, and press ⌘R. Running from Xcode uses `Pare.storekit`, so tip purchases can be tested without real money.
