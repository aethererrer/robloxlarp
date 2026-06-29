# Build Instructions → Unsigned IPA for KSign

## What's here
A Swift iOS app (WebView shell) that:
- Fetches the latest Roblox iOS CDN version hash
- Shows App Store version info
- Displays all CDN download links with copy buttons
- Flags CDN vs App Store version mismatches

## How to build on a Mac

```bash
# 1. Open the project
open RobloxIPATool.xcodeproj

# 2. In Xcode: set Signing to "Sign to Run Locally" or just any Team
# 3. Product → Archive
# 4. Distribute App → Ad Hoc or Development → export IPA
```

Or via command line:
```bash
xcodebuild -project RobloxIPATool.xcodeproj \
           -scheme RobloxIPATool \
           -configuration Release \
           -sdk iphoneos \
           -archivePath build/RobloxIPATool.xcarchive \
           archive

xcodebuild -exportArchive \
           -archivePath build/RobloxIPATool.xcarchive \
           -exportOptionsPlist ExportOptions.plist \
           -exportPath build/
```

## Sign with KSign on iPhone
1. Transfer the `.ipa` file to your iPhone (AirDrop, Files app, etc.)
2. Open KSign
3. Import IPA → sign with your certificate
4. Install
