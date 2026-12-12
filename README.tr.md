<div align="center">

<img src="Brand/banner.jpg" alt="Loglet — Manuel bütçe takibi" width="100%">

**iPhone için gizlilik odaklı, çevrimdışı manuel bütçe takipçisi.**

[English](README.md) · [Türkçe](README.tr.md) · [Sürüm notları](RELEASE_NOTES.md)

</div>

## Genel bakış

Loglet, banka bağlamadan, hesap açmadan, reklam görmeden veya abonelik ödemeden harcamalarını anlamak isteyenler için tasarlandı. Backend, analitik veya üçüncü taraf SDK yok.

## Özellikler

- Kalan bütçe, harcanan tutar ve günlük harcanabilir limit.
- Hızlı manuel harcama ve ek gelir girişi, sekiz kategori, isteğe bağlı not ve tarih.
- Aranabilir işlem geçmişi, düzenleme, kaydırarak silme ve son silinen işlemi geri alma.
- Maaş gününe göre bütçe döngüsü (1–31; kısa aylarda son gün).
- Günlük çubuk grafik ve geçmiş/mevcut dönem kategori dağılımı.
- Yerel SwiftData saklama; tam JSON yedeği ve geri yükleme; CSV işlem aktarımı, kimliğe göre tekrarsız içe aktarma.
- Para birimi gösterimi, sistem/açık/koyu tema, uygulama içi dil seçimi, ana ekran/geçmiş/raporlarda tutar gizleme.
- 12 dil: İngilizce, Türkçe, Almanca, Fransızca, İspanyolca, İtalyanca, Portekizce, Rusça, Basitleştirilmiş Çince, Japonca, Korece ve Arapça (RTL yerleşim).

## Derleme ve kurulum

`Loglet.xcodeproj` dosyasını Xcode 26 veya daha yeni sürümde aç. Minimum hedef iOS 17. İmza takımını seçip iPhone veya simülatörde çalıştır. Harici bağımlılık yok. `swift test` finans çekirdeğinin bağımsız testlerini Linux veya macOS'ta çalıştırır.

[GitHub Actions iş akışı](.github/workflows/build.yml) simülatör uygulamasını ve tek arm64 unsigned cihaz IPA'sını derler; uyumlu `v1.0.0` etiketi başarılı derlemeden sonra GitHub Release yayımlar. **Bu teslim için IPA veya Release üretilmedi/doğrulanmadı.** Sideload için AltStore Classic, SideStore veya uyumlu bir imzalama yöntemi gerekir.

Ortak [2xytalha AltStore/SideStore kaynağı](https://raw.githubusercontent.com/2xytalha/my-webpage/main/sideload/source.json). Loglet henüz kataloğa eklenmedi; gerçek indirilebilir release oluşunca eklenmeli.

## Veri ve gizlilik

Uygulama banka bağlantısı kurmaz veya geliştirici sunucusuna veri göndermez. SwiftData ile yerelde saklar. JSON, tüm veriyi ve ayarları onay sonrasında mevcut verinin yerine geri yükler; CSV yalnızca işlemleri aktarır ve yeni kimlikleri ekler. CSV şeması `id,date,amount,category,note,kind`; tarihler ISO 8601, tutarlar noktalı ondalık biçimindedir. Yalnızca güvenilir kaynaklardan yedek içe aktar. Uygulamayı silmeden veya geri yüklemeden önce yedek al. Para birimi değişikliği kur dönüşümü yapmaz; bütçe/döngü ayarı geçmiş rapor sınırlarını da etkiler. Tutar gizleme görsel bir özelliktir, kimlik doğrulama kilidi değildir.

## Geliştirme durumu

Çekirdek birim testleri yerelde çalıştırıldı; Xcode derlemesi, cihaz etkileşimi, cihazda kalıcılık, erişilebilirlik, RTL yerleşim ve çeviriler Apple platformunda doğrulanmalıdır. Tekrarlayan faturalar, taksit, widget, Kestirmeler, devir, çoklu cüzdan, özel kategoriler, biyometrik kilit ve bildirimler bu MVP'ye dahil değildir.

## Lisans

MIT (yeni proje için önerilen varsayılan seçim). © 2026 Talha Ateş.

[Geliştirici: 2xytalha](https://github.com/2xytalha)

**No ads. No subscriptions. Just code.**

## 1.1 planlama araçları

Tekrarlayan işlemler, taksitler, cüzdanlar, birikim ve borçlar, kategori limitleri, devreden bütçe, takvim, hesap makinesi, analiz ve PDF raporu. Demo geçicidir; gerçek kayıtları değiştirmez. CSV yalnızca işlemleri, JSON planlama verilerini de içerir.

### 1.2 geçişi

Paket kimliği `com.talhaates.loglet` oldu. Eski uygulamadan JSON dışa aktarın ve yeni uygulamaya aktarın. Fişler JSON yedeğine dahildir, CSV'ye dahil değildir. Haftalık özet en son uygulama oturumundaki kayıtlardan planlanır.

### 1.3.0

Yenilenen ana ekran, dil yönü sıfırlama, renk adları, çevrimdışı tasarruf önerileri, istek listesi, maaş günü geri sayımı, temalar, animasyonlu sayaçlar, titreşim ayarı, hızlı işlemler, abonelik simülatörü, etkileşimli grafik, en büyük 10 harcama, yedek hatırlatması, isteğe bağlı GitHub güncelleme kontrolü ve sürüm geçmişi.

### 1.4.0

İsteğe bağlı işlem konumu yerel saklanır, JSON ve CSV'ye eklenir. Geliştirici fotoğrafı CI sırasında uygulamaya gömülür; çalışma sırasında ağ isteği yoktur. Fotoğrafsız yerel kaynak derlemelerinde baş harfler görünür.

## 1.5.0 — Tasarım güncellemesi

Yeni uygulama kimliği, Plan ve Ayarlar detay ekranlarında ortak tasarım, Orman temasından Yeşil temaya güvenli geçiş. Xcode öncesinde macOS üzerinde `bash Scripts/prepare-brand.sh` çalıştırılabilir. CI yalnızca cihaz IPA'sı derler.
