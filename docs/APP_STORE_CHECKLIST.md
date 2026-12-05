# iOS App Store Release Checklist — Nhắc Nhở

Hướng dẫn từng bước để đóng gói, kiểm duyệt và phát hành **Nhắc Nhở** (`com.phidang.nhacNho`) lên Apple App Store & TestFlight từ môi trường phát triển Windows.

---

## 1. Tài khoản & Cấu hình Apple Developer
- [ ] Đăng ký **Apple Developer Program** (99 USD/năm) tại [developer.apple.com](https://developer.apple.com/programs/).
- [ ] Tạo **App ID** trên Certificates, Identifiers & Profiles với Bundle ID chính xác:
  - `com.phidang.nhacNho`
- [ ] (Tùy chọn cho nhắc thuốc Time-Sensitive) Bật capability **Time Sensitive Notifications** trong App ID nếu muốn nhắc uống thuốc ưu tiên hiển thị xuyên qua Focus Mode trên iOS 15+.
- [ ] Tạo **Apple Distribution Certificate** (`.p12`) và **App Store Provisioning Profile** (`.mobileprovision`).
- [ ] Tạo **App Store Connect API Key** (`AuthKey_<KEY_ID>.p8`, quyền *App Manager*) trong *App Store Connect → Users and Access → Integrations → App Store Connect API*.

---

## 2. Kiểm tra Kỹ thuật & Tuân thủ Apple trước khi Build
- [x] **Privacy Manifest (`nhac_nho/ios/Runner/PrivacyInfo.xcprivacy`):**
  - Đã khai báo `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`.
  - Đã khai báo 3 Required Reason APIs: `UserDefaults` (`CA92.1`), `FileTimestamp` (`C617.1`), `SystemBootTime` (`35F9.1`).
  - Đã đăng ký vào `PBXResourcesBuildPhase` trong `ios/Runner.xcodeproj/project.pbxproj`.
- [x] **`Info.plist` Hardening (`nhac_nho/ios/Runner/Info.plist`):**
  - `CFBundleDisplayName` = `Nhắc Nhở`.
  - `CFBundleLocalizations` = `vi`, `en`.
  - `ITSAppUsesNonExemptEncryption` = `false` (không dùng mã hóa xuất khẩu, bỏ qua bước khai báo Export Compliance mỗi lần nộp bản mới).
  - Không khai báo `UIBackgroundModes` thừa (tránh từ chối theo Guideline 2.5.4).
- [x] **AppDelegate (`nhac_nho/ios/Runner/AppDelegate.swift`):**
  - Đã `import UserNotifications` và gán `UNUserNotificationCenter.current().delegate`.
- [x] **iOS 64-Notification Limit Guard:**
  - `NotificationSchedulerImpl` giới hạn tối đa **60 thông báo** trong sliding window trên iOS/macOS và **ưu tiên lịch uống thuốc (`medication`) lên đầu** để nhắc uống nước định kỳ không bao giờ đẩy mất nhắc thuốc.
- [x] **Platform Guardrails:**
  - Không hiển thị các mục chỉ dành cho Android (`Exact Alarm`, `Battery Optimization`, `dontkillmyapp.com`, hướng dẫn Samsung/Xiaomi/Oppo) khi chạy trên iOS.
- [ ] **App Icon Alpha-Channel Check:**
  - Kiểm tra toàn bộ file PNG trong `nhac_nho/ios/Runner/Assets.xcassets/AppIcon.appiconset/` (đặc biệt ảnh `1024x1024`) **không chứa kênh alpha / nền trong suốt** (Apple sẽ từ chối khi upload IPA nếu icon có alpha channel).
- [ ] **Phiên bản trong `pubspec.yaml`:**
  - Tăng `version: 1.0.0+1` (`CFBundleShortVersionString` + `CFBundleVersion`) trước mỗi lần nộp bản mới.

---

## 3. Build & Nộp TestFlight từ Windows (Không cần máy Mac tại chỗ)

### Cách A: GitHub Actions (`macos-latest`) — Đã cấu hình sẵn
Workflow nằm tại [ios_release.yml](file:///d:/03_Projects/nhac_nho_workspace/.github/workflows/ios_release.yml):
1. Mỗi PR / push vào `main` tự động chạy trên `macos-latest`:
   - `flutter analyze`
   - `flutter test`
   - `plutil -lint ios/Runner/PrivacyInfo.xcprivacy` & `Info.plist`
   - `flutter build ipa --release --no-codesign`
2. Để upload lên **TestFlight**, thêm 7 Repository Secrets trong GitHub Settings → Secrets and variables → Actions:
   - `IOS_BUILD_CERTIFICATE_BASE64`
   - `IOS_P12_PASSWORD`
   - `IOS_PROVISIONING_PROFILE_BASE64`
   - `IOS_EXPORT_OPTIONS_PLIST_BASE64`
   - `APP_STORE_CONNECT_API_KEY_ID`
   - `APP_STORE_CONNECT_ISSUER_ID`
   - `APP_STORE_CONNECT_API_KEY_P8`
3. Vào tab **Actions → iOS Build & TestFlight Release → Run workflow**, bật `upload_testflight = true`.

### Cách B: Codemagic (Thay thế có giao diện ký số tự động)
1. Kết nối repo GitHub với [codemagic.io](https://codemagic.io/).
2. Chọn thư mục project `nhac_nho`, kết nối App Store Connect API Key để Codemagic tự động quản lý Certificate & Provisioning Profile.
3. Chạy build iOS Release và bật tự động phát hành lên TestFlight.

---

## 4. App Store Connect Metadata & App Review Notes
- [ ] **Privacy Policy URL:** Publish [PRIVACY_POLICY.md](file:///d:/03_Projects/nhac_nho_workspace/docs/PRIVACY_POLICY.md) lên GitHub Pages (hoặc link raw/web cố định) và điền vào mục *App Privacy → Privacy Policy URL*.
- [ ] **App Privacy Nutrition Label:** Chọn **"Data Not Collected"** (khớp hoàn toàn với `PrivacyInfo.xcprivacy`).
- [ ] **Screenshots:** Chuẩn bị tối thiểu bộ ảnh cho **iPhone 6.9"** (hoặc 6.7") và **iPad Pro 13"** (nếu giữ `TARGETED_DEVICE_FAMILY = "1,2"`).
- [ ] **App Review Information → Notes (Mẫu gửi Reviewer Apple):**
  > **100% Offline App — No Login Required:** Nhắc Nhở operates completely offline and does not require any account or network connection.  
  > **Medical / Health Disclaimer (Guideline 1.4.1):** All nutrition, sleep, and medication reminder features are strictly informational and personal scheduling tools based on user-entered schedules. Scientific references (WHO/WPRO Asian BMI cutoffs, NIH/PubMed Mifflin-St Jeor BMR equation, CDC Sleep Duration Guidelines, and Vietnam Ministry of Health guidance) and non-diagnostic disclaimers are displayed in-app.  
  > **Local Notifications:** Used only for user-configured local reminders (including interactive Lock Screen actions: Mark Done and Snooze 10 minutes).
