# Manuel Bütçe Takipçisi — Pazar Analizi ve Proje Brifi

> **Bağlam Notu:** Bu belge; sıfır backend, banka bağlantısız, reklamsız ve aboneliksiz bir **manuel bütçe ve harcama takipçisi** uygulaması için yapılmış rakip analizini, ilk sürüm (MVP) gereksinimlerini, gelişmiş özellikleri, pazar fırsatlarını ve platform (PWA vs. SwiftUI) karar kriterlerini içerir.

---

## 1. Ürün Vizyonu ve Konumlandırma

* **Temel Vaat:** *"Bankanızı bağlamayın, hesap açmayın, veriniz telefonunuzda kalsın, sıfır abonelik."*
* **Çözülen Sorun:** Kullanıcıların mevcut bütçe uygulamalarındaki iki büyük şikayetini ortadan kaldırmak:
  1. **Gizlilik ve Güvenlik Endişesi:** Banka hesaplarını üçüncü parti uygulamalara bağlama zorunluluğu ve veri satışı.
  2. **Abonelik Yorgunluğu:** Tasarruf etmek isteyen kullanıcılardan her ay 10–15$ abonelik ücreti talep edilmesi veya agresif reklamlar gösterilmesi.
* **Çekirdek Kural ("3 Saniye Kuralı"):** Manuel bir takipçinin hayatta kalması için kullanıcı kasadan çıkarken harcamasını 2–3 saniye içinde girebilmelidir.

---

## 2. Rakip Uygulamalar Analizi

| Uygulama | Ana Güçlü Yönü | Giriş / Veri Mantığı | Öne Çıkan Zayıf Yön / Fırsat |
| :--- | :--- | :--- | :--- |
| **YNAB** | "Sıfır tabanlı bütçe" metodolojisinin lideri, yüksek bağlılık | Banka senkronizasyonu + manuel zarf dağıtımı | Aylık ~15$ / yıllık ~109$ ile çok pahalı; sadece ne harcadığını görmek isteyenler için fazla karmaşık |
| **Monefy** | Pasta grafik üzerinden tek dokunuşla hızlı manuel kategori girişi | Tamamen manuel + bulut senkronizasyonu | Eskimiş arayüz; özel kategori, çoklu para birimi ve cihaz eşitleme abonelik arkasında |
| **Money Manager (Realbyte)** | Çift taraflı kayıt, kredi kartı kesim tarihi ve taksit desteği | Manuel + yerel veritabanı / yedekleme | Excel tablosunu andıran kalabalık arayüz; ücretsiz sürümde reklamlar ve yüksek giriş sürtünmesi |
| **Buddy** | Modern arayüz, kategori bazlı ilerleme çubukları, ortak bütçe | Manuel veya desteklenen ülkelerde banka bağlantısı | Temel raporlama ve sınırsız bütçe için agresif abonelik duvarı |
| **Wallet (BudgetBakers)** | Kapsamlı grafikler, çoklu para birimi, tek seferlik (Lifetime) paket | Banka senkronizasyonu + manuel | Kalabalık ekranlar, sık kopan banka bağlantıları ve sürekli Pro yükseltme bildirimleri |
| **Dime** | Ücretsiz, reklamsız, minimalist SwiftUI tasarımı ve iCloud yedeği | Sıfır sunucu, cihaz içi + iCloud | Yalnızca iOS'ta var; taksit, detaylı dışa aktarım ve web/Android erişimi zayıf |
| **Cashew** | Modern arayüz, esnek bütçe kuralları ve tek seferlik Pro seçeneği | Yerel öncelikli + isteğe bağlı Google Drive yedeği | Fazla ayar ve seçenek yüzünden "aç-yaz-kapat" sadeliğini arayan kullanıcıyı yorabiliyor |

---

## 3. Olmazsa Olmaz Özellikler (MVP)

İlk sürümde sürtünmesiz ve hızlı bir deneyim sunacak 7 çekirdek modül:

1. **Tek Bakışta "Kalan Bütçe" Ana Ekranı:** Uygulama açılır açılmaz en üstte büyük ve net bir kalan bütçe göstergesi (opsiyonel olarak *günlük harcanabilir limit = kalan tutar / ayın kalan günü*) ve hemen altında son harcamalar listesi.
2. **2 Saniyede Harcama Girişi:** Tek dokunuşla tutar girişi (doğrudan numpad), ekranda hazır 4–5 temel kategori (*Yemek, Fatura, Ulaşım, Market, Keyif* vb.) ve opsiyonel tek satır not alanı.
3. **Sıfır Backend ve Veri Taşınabilirliği:** Verilerin tamamen kullanıcının cihazında saklanması (iOS için `SwiftData`, Web/PWA için `LocalStorage` / `IndexedDB`) ve tek tıkla **JSON / CSV dışa ve içe aktarım (export/import)**.
4. **Sade ve Okunabilir Görselleştirme:** Karmaşık finansal grafikler yerine sade bir aylık harcama çubuk grafiği (bar chart) ve kategori bazlı ilerleme çubukları.
5. **Özel Bütçe Döngüsü (Maaş Günü Ayarı):** Ayın 1'ine sabitlenmek yerine kullanıcının maaş gününe göre (ör. ayın 15'i veya 5'i) bütçe başlangıç gününü seçebilmesi.
6. **Hızlı Düzenleme, Silme ve Geri Alma (Undo):** Yanlış girilen harcamayı sola kaydırarak silme ve "Geri Al" çubuğuyla anında kurtarma.
7. **Hesapsız ve Sürtünmesiz Başlangıç:** E-posta doğrulama veya şifre ekranı olmadan yalnızca *"Aylık bütçen ne kadar?"* sorusuyla 10 saniyede aktif kullanıma geçiş.

---

## 4. Gelişmiş Özellikler (Büyüme ve Tek Seferlik Pro Katmanı)

Çekirdek sadeliği bozmadan uygulamayı rakiplerden ayıracak ve tek seferlik (Pay Once / Lifetime) gelir getirebilecek özellikler:

### Akıllı Giriş ve Otomasyon (Banka Bağlantısız)
* **Tekrarlayan Sabit Giderler:** Kira, internet, dijital abonelikler ve faturaların her ay otomatik düşülmesi.
* **Dahili Hesap Makinesi Klavyesi:** Tutar girerken doğrudan `240 / 2` veya `85 + 35` işlemi yapabilme.
* **Hızlı Widget ve Kısayollar (iOS):** Ana ekran/kilit ekranı widget'ından tek dokunuşla harcama ekranını açma; iOS Kestirmeler (Shortcuts) ile Apple Pay / NFC dokunuşu sonrası otomatik harcama penceresi tetikleme.
* **Sık Harcama Şablonları:** "Sabah Kahvesi", "Ulaşım" gibi tek dokunuşlu hazır kısayollar.

### Gerçek Hayat Finans Araçları
* **Kredi Kartı Taksit Takibi:** *"12.000₺ / 6 Taksit"* girildiğinde gelecek 6 ayın bütçesinden otomatik 2.000₺ düşmesi (özellikle Türkiye pazarı için kritik).
* **Gelir / Ek Bütçe ve Devir (Rollover):** Bir aydan artan paranın (veya aşımın) sonraki aya devredilip edilmeyeceğini seçebilme.
* **Çoklu Para Birimi ve Cüzdan:** Nakit, kredi kartı ve döviz/altın hesaplarını ayrı cüzdanlarda takip edebilme.
* **Yerel Bütçe Uyarıları:** Bütçenin veya bir kategorinin %80'ine ulaşıldığında cihaz içi nazik bildirim; isteğe bağlı akşam harcama girme hatırlatıcısı.

### Gizlilik, Yedekleme ve Kişiselleştirme
* **Gizlilik (Blur) Modu:** Toplu taşımada veya kalabalık ortamda tek dokunuşla bakiyeleri bulanıklaştırma.
* **Biyometrik Kilit:** FaceID / TouchID ile uygulama erişim koruması.
* **Kullanıcıya Ait Bulut Yedeği:** Özel sunucu kurmadan iCloud (iOS) veya periyodik JSON yedek hatırlatıcısı.
* **Özel Kategori ve Temalar:** Minimal koyu/açık temalar, vurgu rengi seçimi ve özel kategori limitleri.

---

## 5. Farklılaşma ve Gelir Stratejisi

* **"Bağımsız / Esnaf Geliştirici" Güven Dili:** Banka bağlantısı istememek ve veriyi cihazda tutmak bir eksiklik değil, ana satış argümanı olarak konumlandırılmalıdır.
* **Abonelik Yerine Tek Seferlik Ödeme (Pay Once):** Bütçe yapmaya çalışan kullanıcıya aylık abonelik satmak ters tepki yaratır. Temel kullanım tamamen ücretsiz tutulup; taksit takibi, sınırsız kategori, özel temalar ve gelişmiş dışa aktarım özellikleri tek seferlik makul bir ücretle (veya gönüllü destek paketiyle) sunulmalıdır.
* **Suçluluk Yerine Netlik:** Kırmızı alarm ekranları yerine *"Günlük harcanabilir limitin: 420₺"* gibi yapıcı ve sade bir dil kullanılmalıdır.

---

## 6. Teknik Platform Kararı: PWA mı, SwiftUI (iOS) mı?

| Kriter | Web PWA (`LocalStorage` / `IndexedDB`) | Native iOS (`SwiftUI` + `SwiftData`) |
| :--- | :--- | :--- |
| **Erişim** | Tek kod tabanıyla iOS, Android ve Masaüstü | Yalnızca iOS ekosistemi |
| **Geliştirme ve Yayın** | Anında yayın, App Store komisyonu ve incelemesi yok | 1–2 günde hızlı MVP, App Store inceleme süreci gerekli |
| **Veri Kalıcılığı Riski** | Safari, 7 gün kullanılmayan PWA verilerini silebilir ("Ana Ekrana Ekle" ve JSON yedeği şart) | `SwiftData` + isteğe bağlı iCloud ile yüksek veri güvenliği |
| **Donanım & Gelir** | Widget ve NFC kısıtlı; ödeme için harici altyapı gerekir | Ana ekran Widget, FaceID, Shortcuts ve App Store tek seferlik IAP ile doğrudan gelir |
