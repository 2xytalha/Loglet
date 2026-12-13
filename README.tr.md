<div align="center">

<img src="Brand/banner.jpg" alt="Loglet" width="100%">

**Paranı sade bir şekilde kaydet.**

iPhone için native, gizlilik odaklı ve çevrimdışı manuel bütçe takipçisi.

[![iOS](https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/ios/)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-Native-F05138?logo=swift&logoColor=white)](https://developer.apple.com/swiftui/)
[![Version](https://img.shields.io/github/v/release/2xytalha/Loglet?color=216e4f&label=release)](https://github.com/2xytalha/Loglet/releases)
[![Build](https://github.com/2xytalha/Loglet/actions/workflows/build.yml/badge.svg)](https://github.com/2xytalha/Loglet/actions/workflows/build.yml)

[**IPA İndir**](https://github.com/2xytalha/Loglet/releases/latest) · [Sürüm geçmişi](CHANGELOG.md) · [English](README.md)

</div>

## Loglet nedir?

Loglet banka hesabını bağlamadan paranı nereye harcadığını anlamana yardımcı olur. Bütçeni ve maaş gününü belirle, gelir ve giderlerini kaydet, ödemelerini planla ve harcamalarını incele.

**Ücretsiz, açık kaynak; reklam, üyelik, abonelik veya analiz sistemi yok.**

| 12 dil | 9 vurgu teması | Çevrimdışı öncelikli |
| :---: | :---: | :---: |
| Uygulama içinden değiştir | Sistem, açık veya koyu | Finansal kayıtlar cihazında kalır |

## Nasıl kullanılır?

| Adım | İşlem |
| :--- | :--- |
| Bütçeni belirle | Aylık bütçe, para birimi ve dönem gününü seç. |
| İşlem kaydet | Tutar, kategori, isteğe bağlı not, konum, etiket veya fiş ekle. |
| Harcamalarını incele | Kalan bütçeyi, günlük limiti, geçmişi ve grafikleri gör. |
| Planla | Cüzdanları, tekrarlayan ödemeleri, taksitleri, borçları ve birikim hedeflerini yönet. |
| Yedekle | Tam geri yükleme için JSON, işlem aktarımı için CSV dışa aktar. |

## Özellikler

| | |
| :--- | :--- |
| **Bütçe ve günlük takip** <br> Maaş gününe göre dönemler, günlük limit, harcamama hedefi, hızlı kayıt ve tasarruf önerileri. | **İşlemler** <br> Özel kategoriler, etiketler, favoriler, fişler, çevrimdışı OCR, manuel konum, iadeler, bölünmüş harcamalar, toplu işlemler ve son silinenler. |
| **Finans planlama** <br> Cüzdanlar, tekrarlayan ödemeler, abonelikler, taksitler, hedefler, borçlar, kategori limitleri, devreden bütçe, istek listesi ve iptal simülatörü. | **Raporlar** <br> Grafikler, takvim, ısı haritası, karşılaştırmalar, özel dönemler, tahminler, en büyük harcamalar, PDF ve Wrapped. |
| **Gizlilik ve yedekler** <br> Yerel SwiftData, JSON/CSV aktarımı, yerel yedekler, isteğe bağlı biyometrik kilit ve gizlilik ekranı. | **iPhone için geliştirildi** <br> Native SwiftUI, desteklenen iOS 26 Liquid Glass, 9 renk, açık/koyu görünüm, titreşim, 12 dil ve Arapça RTL. |

### Dokuz vurgu teması

`Yeşil` · `Mavi` · `Mor` · `Turuncu` · `Pembe` · `Okyanus` · `Gece yarısı` · `Gün batımı` · `Lavanta`

## Desteklenen diller

| | | |
| :--- | :--- | :--- |
| 🇹🇷 Türkçe | 🇬🇧 English | 🇨🇳 简体中文 |
| 🇯🇵 日本語 | 🇸🇦 العربية | 🇩🇪 Deutsch |
| 🇪🇸 Español | 🇵🇹 Português | 🇫🇷 Français |
| 🇮🇹 Italiano | 🇰🇷 한국어 | 🇷🇺 Русский |

## Sideloading (Kurulum)

iOS 17 ve üzeri için [AltStore Classic](https://altstore.io/) veya [SideStore](https://sidestore.io/) kullan.

### Ortak kaynağı ekle

**Sources / Kaynaklar → +** bölümüne ortak **2xytalha** adresini ekle. Loglet, v1.5.2 itibarıyla doğrulanmış IPA yayınlanıp katalog yenilendiğinde kaynakta yer alır.

```text
https://raw.githubusercontent.com/2xytalha/my-webpage/main/sideload/source.json
```

[Ortak kaynak dosyası](https://raw.githubusercontent.com/2xytalha/my-webpage/main/sideload/source.json) · [Katalog bilgileri](https://github.com/2xytalha/my-webpage/tree/main/sideload)

Bu kaynak AltStore PAL için değildir.

### IPA dosyasını manuel kur

1. [Releases](https://github.com/2xytalha/Loglet/releases) sayfasından güncel `Loglet-v<sürüm>-unsigned.ipa` dosyasını indir.
2. AltStore Classic veya SideStore'da **My Apps → +** bölümünden dosyayı seç.
3. Güncellerken aynı paket kimliğini (`com.talhaates.loglet`) ve uyumlu imzalama kimliğini koru.

IPA kurulmadan önce imzalanmalıdır. v1.0–1.1 farklı paket kimliği kullanıyordu; bu sürümlerden geçmeden önce JSON dışa aktar.

## Yedekler

- JSON, finansal kayıtları, kayıt içi ayarları, planlama verilerini ve fişleri içerir. İlk kurulumdan veya **Ayarlar → Veri ve yedekleme → Dosya içe aktar** yoluyla yedeği seçip önizle ve onayla.
- CSV mevcut işlem kimliklerini çoğaltmadan yeni kayıtları ekler; fişler, planlama verileri ve diğer üst veriler dahil değildir.
- Uygulamayı silmeden önce dışarıda bir JSON kopyası tut. Yerel yedekler uygulama alanında kalır. Tam geri yükleme, eski kayıtların yerel kurtarma kopyasını önce saklar.

Para birimi değişimi kur dönüşümü yapmaz. Tahminler ve tasarruf hesapları bilgilendirme amaçlıdır. OCR önerileri kontrol edilmelidir. Haftalık bildirimler son uygulama oturumuna dayanır.

## Kaynak koddan derleme

Xcode 26 veya üzeri kurulu macOS ortamında:

```bash
git clone https://github.com/2xytalha/Loglet.git
cd Loglet
bash Scripts/prepare-brand.sh
swift test
open Loglet.xcodeproj
```

Gerçek iPhone'da çalıştırmak için imzalama takımını seç. [GitHub Actions](.github/workflows/build.yml) finans çekirdeğini test eder ve tek bir imzasız arm64 cihaz IPA'sı üretir. Simulator IPA üretilmez. Geliştirici fotoğrafı CI sırasında gömülür.

## Gizlilik

Loglet geliştiriciye ait bir backend kullanmaz ve bankaya bağlanmaz. Finansal veriler cihazda saklanır. Manuel güncelleme kontrolü finansal verileri göndermeden GitHub'a erişir. Bildirim ve kimlik doğrulama izinleri isteğe bağlıdır.

## Geri bildirim

Hataları ve önerileri [GitHub Issues](https://github.com/2xytalha/Loglet/issues) üzerinden uygulama/iOS sürümü ve tekrar adımlarıyla paylaş. Özel finans kayıtlarını veya kimlik bilgilerini paylaşma.

## Geliştirici

**Talha Ateş**

[GitHub](https://github.com/2xytalha) · [Web sitesi](https://talhaates.qd.je) · [MIT lisansı](LICENSE)

---

<div align="center">No ads. No subscriptions. Just code.</div>

### Animasyon

D3 Motion Pro'dan esinlenen animasyonlar yalnızca native SwiftUI ile uygulanır. Sistem Hareketi Azalt ayarı desteklenir; JavaScript çalışma zamanı veya animasyon bağımlılığı yoktur.
