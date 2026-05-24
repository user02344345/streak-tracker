# iOS-specific config (do once after `flutter create`)

After running `flutter create --platforms=ios,web .`, edit `ios/Runner/Info.plist` to add the entries below — they're required by `flutter_local_notifications` and `sign_in_with_apple`.

## `ios/Runner/Info.plist`

Add inside the top-level `<dict>`:

```xml
<key>UIBackgroundModes</key>
<array>
  <string>fetch</string>
  <string>remote-notification</string>
</array>

<!-- Optional but recommended -->
<key>NSUserNotificationsUsageDescription</key>
<string>Streak Tracker uses notifications to remind you to log your habits.</string>
```

## Capabilities (in Xcode → Runner target → Signing & Capabilities)

- **Push Notifications** — required for local notifications on physical devices
- **Sign in with Apple** — required if you want Apple auth on iOS

## Minimum deployment target

Set `ios/Podfile` platform to `13.0`:

```ruby
platform :ios, '13.0'
```

## Google Sign-In URL scheme

In `ios/Runner/Info.plist`, add a URL type using the `REVERSED_CLIENT_ID` from `GoogleService-Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.YOUR_REVERSED_CLIENT_ID</string>
    </array>
  </dict>
</array>
```
