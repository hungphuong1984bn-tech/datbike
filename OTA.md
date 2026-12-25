# Cấu hình OTA (làm một lần)
1. Kho phải công khai (hoặc gói GitHub cho phép Pages/Release công khai).
2. Settings → Pages → Source: GitHub Actions.
3. Tạo khóa ký manifest:
   openssl genpkey -algorithm ed25519 -out ota.pem
   openssl pkey -in ota.pem -pubout -outform DER | tail -c 32 | base64
   Secret OTA_SIGNING_KEY = nội dung ota.pem; Variable OTA_PUBLIC_KEY = dòng base64.
4. Tạo keystore APK (nếu chưa có):
   keytool -genkeypair -keystore release.jks -alias thbike -keyalg RSA -keysize 2048 -validity 10000
   Secrets: KEYSTORE_BASE64 (base64 -w0 release.jks), STORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD.
   Sao lưu ota.pem và release.jks; không commit.
5. Lần đầu: sao lưu dữ liệu, gỡ bản cũ (ký debug) rồi cài APK mới.

# Phát hành
- Sửa code rồi push main → build APK.
- Chỉ sửa ota/config.json → cập nhật từ xa, không build.
- Ép cập nhật: đặt minimumBuild = số build (tag ota-XXXX) SAU khi bản đó đã phát hành.
- Rollback cấu hình: git revert rồi push.
