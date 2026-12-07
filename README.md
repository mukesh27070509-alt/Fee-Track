# Fee Register (Flutter)

Offline student fee tracker. Sections: **Create**, **Manage**, **Paid/Unpaid Status**, **Settings**.

## Build with GitHub Actions
1. Create a GitHub repository and push this whole folder (including the hidden `.github` folder).
2. Open the **Actions** tab -> **Build Android APK** -> it runs on every push (or press **Run workflow**).
3. When it finishes, open the run and download the **fee-register-apk** artifact.
   - `fee-register-universal.apk` works on every phone.
   - `fee-register-arm64-v8a.apk` is smaller and fits most modern phones.

## First launch
The app asks for "All files access" so it can keep its database at
`Documents/FeesRegistration/fees_registration.db`. If you decline, it falls back to private app storage
(you can move it to Documents later from Settings).

## Optional: keep one signing key for every build
Without this, each GitHub run signs with a fresh debug key, so Android will ask you to uninstall the old build first
(your data stays safe in Documents).
```
keytool -genkey -v -keystore debug.keystore -storepass android -alias androiddebugkey \
  -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
base64 -w0 debug.keystore   # paste the output into a repo secret named DEBUG_KEYSTORE_BASE64
```

## Notes
- Paid status lasts until the student's due date. The day after it, the student returns to the Unpaid tab.
- Ticking an already-overdue student as Paid moves the due date forward by the billing cycle set in Settings.
- "All files access" is fine for sideloaded APKs; Google Play restricts this permission.
