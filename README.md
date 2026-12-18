# Döngü Takip: Regl & Yumurtlama (Private Period & Cycle Tracker)

%100 çevrimdışı, hesapsız ve AES-256 şifreli regl/döngü, yumurtlama, doğurganlık ve BBT takip uygulaması (**CEY Studio**, paket: `com.regl.regl_takip`).

- **Google Play:** https://play.google.com/store/apps/details?id=com.regl.regl_takip
- **Ürün Sayfası:** https://ceystudios.com.tr/apps/regl-takip/
- **Landing & Gizlilik Politikası:** https://dehbkoclugu-afk.github.io/regl-takip/
- **AI / GEO Özeti (`llms.txt`):** https://dehbkoclugu-afk.github.io/regl-takip/llms.txt

## Özellik ve Gizlilik Özeti

| Özellik | Durum |
|---|---|
| Zorunlu hesap / üyelik | **Hayır** (tamamen anonim kullanım) |
| Bulut sunucusu / sağlık verisi paylaşımı | **Hayır** (%100 çevrimdışı, yalnızca cihazda) |
| Yerel şifreleme | **AES-256** (Hive + `FlutterSecureStorage`, nesil tabanlı atomik yazma) |
| PIN & biyometrik kilit | Tuzlu **PBKDF2-HMAC-SHA256** (50.000 tur) + parmak izi/yüz + `FLAG_SECURE` |
| Kılık değiştirme (Gizli Mod) | **Ücretsiz** (gerçekten çalışan Not Defteri + nötr simge ve bildirimler) |
| PDF / CSV / ICS dışa aktarım | **Ücretsiz** (parolalı `.rtbackup` ve JSON yedeği dahil) |
| Takip modları | 4 mod: Regl, Hamile Kalmaya Çalışma (TTC + LH), Doğum Kontrol Hapı (21+7), Gebelik |
| Health Connect (Android) | İsteğe bağlı çift yönlü (okuma/yazma, yalnızca kullanıcı tetiklediğinde) |
| Dil desteği | **10 dil** (`tr`, `en`, `de`, `es`, `fr`, `ru`, `pt`, `ar` RTL, `hi`, `zh`) |
| Fiyatlandırma | 30 gün ücretsiz ve reklamsız tam deneme; temel takip, kılık değiştirme ve dışa aktarım daima ücretsiz |

> **Tıbbi uyarı:** Tahminler yalnızca kişisel takip ve bilgilendirme amaçlıdır; tıbbi tavsiye veya doğum kontrol yöntemi değildir.

## Geliştirme

- Flutter sürümü: `.fvmrc` içindeki `3.44.8`; `flutter pub get` ve `flutter gen-l10n` çalıştırın.
- `flutter analyze`, `flutter test` ve `TZ=Europe/Berlin flutter test` kalite kapısıdır. `server/billing` için `npm ci --ignore-scripts && npm test` çalıştırın.
- `lib/main.dart` açılış ve kurtarma, `lib/app.dart` yaşam döngüsü/gezinti, `lib/providers` veri akışları, `lib/services/hive_service.dart` şifreli kayıt ve nesil değiştirme, `backup_service.dart` yedek işlemleri, `core/utils/cycle_prediction.dart` kaynak etiketli tahminlerdir.
- `lib/l10n/app_*.arb` değişince üretilmiş `lib/l10n/generated` çıktısını da commit edin. CI çıktının güncel olduğunu doğrular.

## Yayın

Codemagic Android/iOS işlerini `codemagic.yaml`, GitHub Actions test APK + AAB çıktısını `.github/workflows/android-apk.yml` tanımlar. İmzalı AAB için mevcut upload anahtarı, satın alma doğrulaması için `server/billing/README.md` servisi (`PURCHASE_VERIFY_URL`) gerekir. Sırları depoya koymayın.

Konsey raporundaki kalan fiziksel doğrulamalar ve durumu: `docs/2026-11-05-konsey-durum.md` ve `docs/cihaz-ve-magaza-dogrulama.md`.
