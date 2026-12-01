# Publishing Pare to the App Store

Everything to copy into App Store Connect, plus the steps in order.

## Steps

### 1. Enroll in the Apple Developer Program (you, about 15 minutes, then a 1–2 day wait)
1. Go to <https://developer.apple.com/programs/enroll/> and sign in with the **same Apple ID you added to Xcode**.
2. Choose **Individual / Sole Proprietor**, confirm your legal name and address, and pay **$99 USD/year**.
3. Wait for the "Welcome to the Apple Developer Program" email.

> As an individual, the App Store lists your **legal name** as the seller. That can't be hidden without enrolling as a company, which requires a D-U-N-S number.

### 2. Agreements, tax and banking (you, needed for tips)
App Store Connect → **Business**:
- Accept the **Paid Apps** agreement (the Free Apps one is automatic). Tips won't work without the Paid Apps agreement.
- Fill in the **tax form**. If you're not a US person, that's the W-8BEN, and you can claim your country's treaty rate.
- Add a **bank account** for payouts.

### 3. Switch signing to the paid team (Claude)
Tell Claude "I'm enrolled". Claude will switch the project to the paid team, register the bundle ID `com.amin.Pare`, and archive and upload the build.

### 4. Create the app record (you)
App Store Connect → **Apps → + → New App**:
| Field | Value |
|---|---|
| Platform | iOS |
| Name | `Pare: Free Photo Cleaner` |
| Primary language | English (U.S.) |
| Bundle ID | `com.amin.Pare` |
| SKU | `pare-ios` |
| User access | Full Access |

### 5. Create the 4 tips (you)
App → **Monetization → In-App Purchases → +**, type **Consumable**, one for each row:

| Reference name | Product ID | Price | Display name | Description |
|---|---|---|---|---|
| Tip Small | `com.amin.Pare.tip.small` | $0.99 | Coffee | Buy the developer a coffee. |
| Tip Medium | `com.amin.Pare.tip.medium` | $2.99 | Pizza Slice | Buy the developer a slice of pizza. |
| Tip Large | `com.amin.Pare.tip.large` | $4.99 | Lunch | Buy the developer lunch. |
| Tip Huge | `com.amin.Pare.tip.huge` | $9.99 | Big Thanks | A big thank-you that covers a month of developer costs. |

For each one, under **Review Information**, upload `AppStore/screenshots/iap-review.png` and add the note: *"Optional tip. Unlocks no content."*

### 6. Fill in the listing (you, copy from below)
- **App Information:** category, age rating (answer **None** to everything, which gives 4+), and the privacy policy URL.
- **Pricing and Availability:** Free, all countries.
- **App Privacy:** click *Get Started*, then choose **"No, we do not collect data from this app"**.
- **iOS App 1.0** page: screenshots, text, build, then **In-App Purchases → +** to attach all 4 tips. The first tips must be submitted together with the app version.

### 7. Submit for Review (you)
Click **Add for Review → Submit**. Review usually takes 1–2 days. If Apple rejects it, paste the message to Claude.

---

## Listing text

**Name** (24/30)
```
Pare: Free Photo Cleaner
```

**Subtitle** (29/30)
```
Swipe to clean. No ads, ever.
```

**Promotional text** (157/170)
```
Free up space in minutes. Swipe left to delete, right to keep. No ads, no subscriptions, no tracking: just a simple, honest photo cleaner made by one person.
```

**Description**
```
Your camera roll is full of blurry shots, screenshots and ten copies of the same sunset. Pare makes cleaning it up quick and oddly satisfying: one photo at a time, one swipe at a time.

SWIPE TO DECIDE
• Swipe left to add a photo to your delete list
• Swipe right to keep it
• Made a mistake? Undo with one tap

GO AT YOUR OWN PACE
• Review month by month, newest first, or shuffled
• Your progress is saved, so photos you've already reviewed never come back
• See each photo's date and size, and play videos right in the card

NOTHING IS DELETED BY ACCIDENT
• Everything you swipe left goes to a delete list first
• Look it over, tap any photo to keep it, then delete them all at once
• Deleted items stay in Recently Deleted for 30 days

TRULY FREE
• No ads. No subscriptions. No paywalls. No "premium" features.
• No tracking, no accounts, no data collection
• Your photos never leave your iPhone

MADE BY ONE PERSON
Pare is built by a solo developer who thinks cleaning your photos shouldn't cost a subscription or an ad every ten swipes. If it helps you, an optional tip covers Apple's yearly developer fee and keeps Pare free for everyone.
```

**Keywords** (98/100)
```
swipe,storage,delete,gallery,camera roll,declutter,cleanup,free up space,organize,tidy,album,video
```

**URLs**
| Field | Value |
|---|---|
| Support URL | `https://bshramin.github.io/pare/` |
| Marketing URL | `https://bshramin.github.io/pare/` |
| Privacy Policy URL | `https://bshramin.github.io/pare/privacy.html` |

**Other fields**
| Field | Value |
|---|---|
| Primary category | Photo & Video |
| Secondary category | Utilities |
| Copyright | `2026 <your legal name>` |
| Price | Free |
| Age rating | 4+ |
| Sign-in required for review | No |

**Screenshots:** upload `AppStore/screenshots/01-swipe.png`, `02-months.png`, `03-review.png` and `04-free.png` (6.9" iPhone, 1320×2868) in that order, under **iPhone 6.9" Display**.

**App Review notes**
```
Pare helps users delete unwanted photos. It only deletes photos after the user confirms in the standard iOS deletion prompt; deleted items go to Recently Deleted.

To test: allow photo access, open any month, swipe left on a few photos, tap the trash icon (top right), then tap "Delete".

Tips: tap ⋯ (top left) → "About & Tip Jar", or the "Support Pare" row at the bottom of the home screen. Tips are optional consumable In-App Purchases and unlock no content; the app is fully functional for free.
```
