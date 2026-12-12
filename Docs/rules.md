# iOS App Development Rules

> Talha Ateş · 2xytalha — “ceo of free stuff”
>
> Bu dosya yeni iOS uygulamalarında ve mevcut projelerin güncellenmesinde uygulanacak genel geliştirme talimatıdır. Projeye özel açık talimatlar önceliklidir. Aksi belirtilmedikçe aşağıdaki kurallar varsayılan kabul edilir.

## 1. Ürün felsefesi — Değişmez kurallar

- Uygulamanın amacı ücretli veya gereksiz yere karmaşık alternatiflerin kaliteli, ücretsiz karşılığını sunmaktır.
- Uygulama tamamen ücretsiz, reklamsız, aboneliksiz ve açık kaynak olmalıdır.
- Paywall, uygulama içi satın alma, ücretli özellik kilidi, kredi sistemi veya zorunlu hesap oluşturma ekleme.
- Temel işlevleri internet bağlantısına, ücretli API'lere veya harici sunuculara bağımlı hale getirme.
- Varsayılan olarak offline-first çalış; mümkün olan her işlemi cihaz üzerinde gerçekleştir. İsteğe bağlı çevrim içi özellikler temel deneyimi engellememelidir.
- Sırf özellik sayısı artsın diye gereksiz işlevler ekleme. Az ama gerçekten kullanışlı ve eksiksiz çalışan özellikleri tercih et.
- Ana yaklaşım: **No ads. No subscriptions. Just code.**

## 2. Native iOS ve teknik yaklaşım

- Uygulamayı Swift ve SwiftUI ile tamamen native geliştir.
- WebView, HTML/CSS/JavaScript tabanlı arayüzler veya web sitesini paketleyerek iOS uygulaması gibi sunma yaklaşımı kullanma.
- Mevcut bir web uygulaması iOS'a taşınıyorsa ekranlarını ve davranışlarını native bileşenlerle yeniden oluştur; istenen tasarım ve özellikleri koru.
- Apple'ın sistem framework'lerini önceliklendir. Gereksiz üçüncü taraf bağımlılıkları ekleme.
- Aksi belirtilmedikçe iOS 17+ desteğini hedefle; proje gerçekten daha yeni bir sürüm gerektiriyorsa gerekçesini belirt. Yeni API'leri availability kontrolleriyle ve uygun geri dönüş tasarımıyla kullan.
- Yerel veriler için ihtiyaca göre SwiftData, UserDefaults veya dosya tabanlı saklama kullan. İş mantığını UI'dan ayır; okunabilir, modüler ve sürdürülebilir kod yaz.
- Widget, Live Activities, Dynamic Island, bildirimler, haptic feedback gibi native özellikleri yalnızca uygulamaya gerçek katkı sağlıyorsa kullan.
- Mevcut projelerde bundle identifier, kullanıcı verileri, yedek uyumluluğu, çalışan özellikler ve gerekli DEBUG araçlarını sebepsiz değiştirme veya kaldırma.

## 3. Tasarım ve kullanıcı deneyimi

- Apple Human Interface Guidelines yaklaşımını takip et. Uygulama iOS'un doğal bir parçası gibi hissettirmelidir.
- Minimal, modern, premium hissiyatlı ve özgün bir tasarım oluştur. Ücretsiz olması kalitesiz görünmesini gerektirmez.
- iOS 26 Liquid Glass tasarımını uygun navigasyon, toolbar ve kontrol alanlarında kullan. Eski sürümlerde uyumlu native alternatifler sun.
- Her ekranı cam efektine, gradient'e, gölgeye veya dekoratif karta boğma. Görsel tercihler uygulamanın karakterine uygun olsun.
- Açık ve koyu mod desteği sun; sistem temasına uyum sağla. Uygunsa manuel tema seçimi de ekle.
- Metin boyutları, kontrast, hizalama, boşluklar, safe area, Dynamic Type ve VoiceOver erişilebilirliğine dikkat et.
- Native navigasyon, sistem ikonları (SF Symbols) ve alışıldık iOS etkileşimlerini tercih et. Ana işlemler kolay erişilebilir olmalı.
- Animasyon ve haptic feedback anlamlı, akıcı ve ölçülü olmalı. Mümkünse başarılı işlemleri, seçimleri ve jestleri doğal görsel geri bildirimle anlat; Reduced Motion tercihini destekle.
- İlk kullanımda gerekiyorsa kısa, görsel ve etkileşimli bir onboarding sun. Kullanıcıyı uzun tanıtım metinleriyle yorma; gerektiğinde rehberi ayarlardan tekrar açabilsin.
- Yükleniyor, boş, hata ve izin reddi durumlarını gerçek ekranlar olarak tasarla. Kritik veya geri alınamaz işlemlerde açık onay ve mümkünse geri alma mekanizması kullan.
- Mevcut bir uygulamanın tasarımını düzenlerken yalnızca istenen alanı değiştir; çalışan tasarımı gereksiz yere baştan kurma.

## 4. Global dil desteği

- En az Türkçe ve İngilizce sun. Global yayın hedefleniyorsa mümkün olduğunca kapsamlı dil desteği planla; 12 dil iyi bir varsayılan hedeftir, kesin sayı proje kapsamına bağlıdır.
- Önerilen başlangıç seti: İngilizce, Türkçe, Almanca, Fransızca, İspanyolca, İtalyanca, Portekizce, Rusça, Basitleştirilmiş Çince, Japonca, Korece ve Arapça.
- Özellikle Çince, Japonca ve Arapçayı sonradan düşünülmüş diller gibi ele alma. CJK metin ölçülerini, Arapça RTL yerleşimini ve uzun çevirileri test et.
- Swift String Catalog (`.xcstrings`) gibi native yerelleştirme yöntemleri kullan; kullanıcıya görünen metinleri doğrudan ekran kodlarına gömme.
- Sistem dilini varsayılan al; uygulama içinde ayarlardan dil değiştirilebilmesini sağla.
- Butonlar, bildirimler, rehber, ayarlar, hata mesajları, erişilebilirlik etiketleri ve izin açıklamaları dahil tüm ilgili metinleri yerelleştir.
- Tarih, saat, sayı ve çoğul ifadelerini ilgili dile/bölgeye göre biçimlendir. Mevcut dil desteğini güncellemelerde azaltma.

## 5. Uygulama adı, ikon ve marka

- Kısa, akılda kalıcı, uygulamanın amacına uygun ve global kullanıma elverişli bir isim tercih et.
- Uygulama ikonu özgün, sade, küçük boyutta okunabilir ve iOS ana ekranına uyumlu olsun.
- Logo; gereksiz yazı, aşırı detay, yapay 3D ve sırf AI üretimi gibi görünen dekorasyon içermemeli.
- Alternatif ikon veya renk temaları varsa ana logonun geometrisini koru; yalnızca renk ve tema değişsin, aksi özellikle istenmedikçe.
- Logo, uygulama içi varlıklar, GitHub banner'ları ve yayın görselleri aynı marka kimliğini taşımalı.
- Yeniden markalama yapıldığında görünür eski isimleri ve eski ikonları kaynak kodda, asset kataloglarında, README'de ve yayın açıklamalarında kontrol et. Bundle ID gibi teknik kimlikleri yalnızca açık gereklilik varsa değiştir.

## 6. Gizlilik, veri ve izinler

- Kullanıcının kişisel verisini varsayılan olarak cihazında tut. Gereksiz analytics, reklam SDK'sı ve takip mekanizması ekleme.
- Sadece gerçekten gerekli sistem izinlerini, ihtiyaç duyuldukları anda iste; izinlerin sebebini anlaşılır biçimde açıkla.
- Uygulama izin verilmediğinde mümkün olan ölçüde çalışmaya devam etmeli ve kullanıcıya uygun yönlendirme sunmalı.
- Veri silme, düzenleme ve varsa dışa/içe aktarma işlemleri güvenli olmalı. Güncellemelerde veri kaybına yol açma.
- Gizlilik açıklamalarını ve varsa privacy manifest'i gerçek veri işleme davranışına ve kullanılan API'lere uygun hazırla. Doğrulanmamış gizlilik iddiaları yazma.
- API anahtarlarını, sertifikaları, provisioning profile'ları veya gizli bilgileri public repoya yükleme.

## 7. Gerçek işlevsellik ve kalite kontrolü

- Placeholder, sahte veri, çalışmayan buton veya yalnızca görsel olarak hazırlanmış özellikleri tamamlanmış gibi teslim etme.
- Yeni özellik eklerken mevcut özellikleri ve kullanıcı deneyimini bozma. Hataları geçici görsel çözümlerle gizleme.
- Projeye uygun otomatik testler yaz; özellikle hesaplama, veri saklama, silme/geri alma ve kritik iş mantığını kontrol et.
- En azından ilk açılış, temel kullanıcı akışı, yeniden açılışta veri korunması, dil/tema değişimi, offline çalışma ve izin durumlarını test etmeyi hedefle.
- Farklı iPhone ekran boyutlarında, açık/koyu modda ve desteklenen iOS sürümlerinde uygun kontrol yap. Mümkünse gerçek cihaz testi gerçekleştir.
- Xcode veya CI derlemesini doğrula. Çalıştırılamayan testleri, derleme eksikliklerini ve gerçek cihazda doğrulanmamış davranışları açıkça belirt; başarılıymış gibi gösterme.

## 8. GitHub, IPA ve yayın akışı

- Uygulamanın tam kaynak kodunu kendi public GitHub reposunda bulundur. Derlenebilir proje dosyalarını, asset'leri, yerelleştirmeleri ve gerekli ayarları dahil et.
- Tekrarlanabilir bir GitHub Actions derleme iş akışı oluştur veya mevcut akışı koru. Sürüm etiketi üzerinden IPA üretimi ve GitHub Release yayınını destekle.
- Varsayılan dağıtım çıktısı: cihaz için tek bir `arm64` unsigned IPA (sideload sırasında imzalanabilir). Simulator çıktısını veya arşivi IPA yerine sunma.
- Sürüm numarası, build numarası, Git etiketi, release açıklaması ve indirilebilir IPA birbiriyle uyumlu olsun. İndirilebilir dosyanın gerçekten mevcut olduğunu kontrol et.
- AltStore/SideStore için her uygulamaya ayrı source oluşturma. Mevcut ortak **2xytalha** source'una ekle ve ilgili README'de ortak kaynağın bağlantısını kullan. Mevcut source URL'sini doğrulamadan uydurma.
- TestFlight ve App Store Connect yayınını ayrı aşama olarak ele al; istenmedikçe bu aşamaları tamamlanmış veya zorunlu kabul etme.
- Açık kaynak lisansını ve mevcut lisans koşullarını koru. Yeni projede lisans seçimi net değilse bunu açıkça belirt.

## 9. README ve release açıklamaları

- Her uygulama için kapsamlı İngilizce `README.md` ve Türkçe `README.tr.md` hazırla. İki sürüm arasında karşılıklı dil bağlantısı bulunmalı ve içerikleri eşleşmeli.
- SwipeClean'de kullanılan temiz README düzenini referans al: üstte yatay, özgün marka görseli; ardından kısa tanıtım, özellikler, ekran görüntüleri (varsa), kurulum, IPA/Release bağlantısı, ortak AltStore/SideStore source bağlantısı, teknik bilgiler ve lisans.
- README görseli düz kare logonun tek başına konulmasından daha iyi bir yatay kompozisyon olsun; gerçek logo ve uygulama renklerini kullan. Gerekirse sade SVG ile hazırla.
- AI slop görünümü, sahte telefon maketleri, gerçek olmayan ekran görüntüleri, aşırı rozet, emoji, gradient ve pazarlama abartısından kaçın.
- GitHub profil README'sinde ise ayrı bir kural uygula: yatay uygulama kartları yerine gerçek uygulama logoları, kısa tagline'lar ve sade bir düzen kullan.
- Release notları İngilizce ve Türkçe olsun; eklenen, iyileştirilen ve düzeltilen gerçek özellikleri açıklasın. Her sürümde README'leri ve gerekiyorsa kurulum bilgilerini güncelle.
- Uygulamanın çalışmayan veya henüz planlanan işlevlerini mevcut özellik gibi tanıtma. Ücretsiz, reklamsız, aboneliksiz, açık kaynak ve offline özelliklerini yalnızca gerçekten karşılanıyorsa belirt.

## 10. Yapay zekâ geliştirme ajanının çalışma biçimi

- Mevcut repo varsa önce kod yapısını, varlıkları, proje ayarlarını ve release iş akışını incele; çalışan parçaları koru.
- Uygulama geliştirme talebi geldiğinde yalnızca örnek kod, plan veya kullanıcının elle uygulayacağı komutlar vermekle yetinme. Mevcut araç ve yetkilerle doğrudan uygulanabilen değişiklikleri tamamla.
- Gereksiz yeniden yazım, kapsam dışı değişiklik ve kullanıcı adına alınmış önemli ürün kararlarından kaçın. Teknik kararlar gerekiyorsa makul varsayılanlar seç ve önemli olanları teslimde belirt.
- Kaynak kodu, tasarım, yerelleştirme, dokümantasyon ve istenen yayın çıktısını tutarlı bir bütün olarak ele al.
- Teslimde nelerin değiştiğini, test/derleme durumunu, varsa repo ve release bağlantılarını ve tamamlanamayan noktaları kısa ve net bildir. Gerçekleştirilmemiş commit, push, build veya release işlemlerini yapılmış gibi sunma.

## Teslim öncesi kontrol listesi

- [ ] Ücretsiz, reklamsız, aboneliksiz ve açık kaynak yaklaşımı korunuyor.
- [ ] Uygulama native SwiftUI; temel işlevler çevrimdışı çalışıyor.
- [ ] Tasarım iOS'a uyumlu; açık/koyu mod, erişilebilirlik ve etkileşimler kontrol edildi.
- [ ] Dil desteği eksiksiz; RTL ve uzun metinler kontrol edildi.
- [ ] Uygulama adı, ikon ve branding güncel ve tutarlı.
- [ ] Veri kaybı, izinler, gizlilik ve kritik işlemler kontrol edildi.
- [ ] Temel özellikler gerçekten çalışıyor; derleme ve test durumu doğrulandı veya sınırlar belirtildi.
- [ ] İngilizce/Türkçe README ve gerçek özelliklere dayalı release notları hazır.
- [ ] İstenen GitHub Release, IPA ve ortak source güncellemesi tamamlandı veya engeller açıklandı.

---

**Kural önceliği:** Projeye özel açık kullanıcı talimatı > ürün felsefesi ve güvenlik gereksinimleri > genel varsayılanlar. Belirli bir uygulamaya ait özellikler, renkler, ekranlar veya dil sayısı başka bir uygulamaya otomatik olarak aktarılmaz. Bu dosya bir genel standarttır; her projeye aynı arayüzü veya aynı işlevleri dayatmaz.
