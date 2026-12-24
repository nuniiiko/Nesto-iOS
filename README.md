# Nesto (iOS)

Kütüphane, kitap kafe ve ortak çalışma alanlarında **masa** ayırtma uygulaması.
[NestoMobile](https://github.com/fatmaccal/NestoMobile) (Expo / React Native) sürümünün
Swift ve SwiftUI ile, **MVVM-R** mimarisinde yeniden yazılmış iOS sürümüdür.

Atatürk Üniversitesi, Bilgisayar Mühendisliği, Mobil Programlama dönem projesi (2026-2027 Güz).

---

## 1. Problem ve hedef kullanıcı

Öğrenciler ve uzaktan çalışanlar çalışacak yer ararken üç şeyi bilmek ister: **boş masa var mı**,
**masada priz, lamba ya da pencere gibi ihtiyaç duyduğum şeyler var mı** ve **gittiğimde yerim hazır
olacak mı**. Nesto bunu kat planı üzerinden gösterir. Masa saatlik ayrılır, mekâna gelince QR kodla
giriş yapılır. Giriş yapılmayan masa 30 dakika sonra başkalarına açılır.

## 2. Ekranlar (Android sürümündeki 7 ekran, QR ile giriş ve hesap ekranları)

| Ekran | Scene klasörü | Ne yapar |
|---|---|---|
| Ana sayfa | `Scenes/Home` | Sıradaki masan, havaya göre masa önerisi, mekânlar, öne çıkan mekânın kat planı |
| Keşfet | `Scenes/Discover` | Arama, tür ve masa özelliği filtresi, mekân listesi |
| Mekân detayı | `Scenes/VenueDetail` | Galeri, hava, kat planı, özellikler, çalışma saatleri, giriş QR kodu |
| Masa seçimi | `Scenes/Tables` | Lambalı kat planı, tercih sıralı masa listesi |
| Saat seçimi / rezervasyon | `Scenes/Reserve` | 14 günlük takvim, gün şeridi, başlangıç/bitiş seçimi, **POST** ile senkron |
| Rezervasyonlarım | `Scenes/Reservations` | Yaklaşan/geçmiş, saat değiştir, iptal, kaydırarak sil |
| Profil | `Scenes/Profile` | Ad-soyad düzenleme, masa tercihleri, çalışma özeti, bildirim izni, çıkış, hesabı silme |
| QR ile giriş | `Scenes/CheckIn` | Kamera ile QR okuma, kamerasız cihazda kodu elle yazma |
| Süren oturum | `Scenes/DeskSession` | QR ile başlayan oturumun geri sayımı, erken bitirme onayı ve cezası, oturum özeti |
| Giriş yap | `Scenes/Login` | E-posta ve şifreyle ya da Apple ile giriş |
| Kayıt ol | `Scenes/SignUp` | Ad, soyad, e-posta, şifre kuralları, KVKK onayı; Apple ile kayıt |
| Aydınlatma Metni | `Scenes/PrivacyNotice` | KVKK aydınlatma metni; kayıttan açılınca "Okudum, anladım" |
| Yönetim (yönetici) | `Scenes/AdminPanel` | Firmalar, giriş kodları, firma düzenleme ve silme, işletme sahibi atama |
| Firma ekle / düzenle | `Scenes/AddVenue` | Ad, semt, tür, çalışma saatleri; eklerken masa sayısı, özellikleri ve sahip e-postası |
| İşletmem (işletme sahibi) | `Scenes/OwnerPanel` | Kendi mekânının bugünkü rezervasyonları, durumları ve sayaç (kimin ayırdığı gösterilmez); firmayı düzenleme ve silme |

## 3. Ödev gereksinimleri nerede karşılanıyor

| Gereksinim | Karşılığı |
|---|---|
| En az 3 işlevsel ekran | 12 ekran (yukarıdaki tablo) |
| Kalıcı veri | **SwiftData** (`Data/Persistence`): hesaplar, rezervasyonlar ve tercihler; **Anahtar Zinciri**: şifre özetleri. Uygulama kapansa da kalır, oturum hatırlanır |
| Ekleme / silme / güncelleme / listeleme | Rezervasyon ekle (`create`), saat değiştir (`reschedule`), iptal (`cancel`), oturumu erken bitir (`endSession`), sil (`delete`), listele (`reservations`); hesap oluştur (`signUp`), ad-soyad ve tercihleri güncelle, hesabı sil (`deleteAccount`) |
| Cihaz özelliği | **Kamera** (AVFoundation QR okuyucu) ve **bildirimler** (UserNotifications: başlamadan 30 dk önce ve girişi unutursan 10 dk sonra) |
| API kullanımı | **GET**: Open-Meteo anlık hava durumu. **POST**: rezervasyonun sunucuya bildirilmesi (DummyJSON) |
| En az 3 özgün özellik | Bölüm 7 |

## 4. Mimari: MVVM-R

```
          ┌──────────── createModule() ────────────┐
          ▼                                         │
 Router ──► ViewModel ──► View (SwiftUI) ──► ViewController (UIHostingController)
   ▲           │                                     │
   │           └── dependencies (repository, servis) │
   └──────────────── setViewController ──────────────┘
```

- **`Base/BaseRouter`**: `push`, `present`, `pop`, `popToRoot`, `replaceStack`, `dismiss`. `viewController` referansı
  `weak` tutulur. Geçişler protokollerle paylaşılır (`VenueDetailRoutable`, `TablesRoutable`,
  `ReserveRoutable`, `CheckInRoutable`, `DeskSessionRoutable`, `TabRoutable`). Bir geçiş tek bir yerde yazılır, ona
  ihtiyaç duyan her router protokole uyarak aynı kodu kullanır.
- **`Base/BaseViewModel<R: RouterProtocol>`**: Router enjeksiyonu, yaşam döngüsü (`viewDidLoad`,
  `viewWillAppear`), Combine abonelikleri ve tek bir `load(...)` yardımcısı içerir. Bu yardımcı
  yükleniyor / yüklendi / hata durumlarını `ViewState` olarak üretir; her ekranda tekrar yazılmaz. `schedule(at:)` ekranı bir sonraki
  eşikte (giriş açıldı, süre bitti) bir kez tazeler.
- **`Base/BaseViewController<Content, ViewModel>`**: SwiftUI görünümünü `UIHostingController` ile sarar.
  Başlık, büyük başlık ve sekme çubuğunu gizleme ayarlarını yapar, yaşam döngüsünü view model'e iletir.
- **View'lar generic**: `HomeView<ViewModel: HomeViewModelInterface>`. View somut sınıfı değil,
  `...ViewModelInterface` protokolünü tanır.
- **Navigasyon her zaman router üzerinden gider.** View'larda `NavigationLink` yoktur. Kök ekranı
  `Application/AppRouter` seçer: oturum yoksa giriş akışı, varsa `UITabBarController` →
  `UINavigationController`. Giriş, kayıt, çıkış ve hesap silme ekranları bir yere geçiş yapmaz;
  yalnızca oturumu değiştirir, geçişi `AppRouter` yapar.
- **Ortak form mantığı**: Giriş ve kayıt view model'leri `Scenes/Auth/AuthFormViewModel`'den türer.
  Gönderim durumu, hata metni ve "Apple ile giriş" bir kez yazılır. Aydınlatma metnini açmak
  `PrivacyNoticeRoutable` protokolüyle giriş, kayıt ve profil router'larında ortaktır.
- **Bağımlılıklar**: `AppDependencies` tek bir yerde kurulur ve router üzerinden her modüle ulaşır.
  Repository ve servisler protokol arkasındadır, bu yüzden testlerde değiştirilebilir.

### Klasör yapısı

```
Nesto/
├── Application/      AppDelegate, SceneDelegate, sekme ve navigasyon kökü, AppDependencies
├── Base/             BaseRouter, BaseViewModel, BaseViewController, ViewState
├── DesignSystem/     Renk, tipografi, boşluk token'ları; Liquid Glass modifier'ları; ortak bileşenler
├── Components/       Uygulamaya özgü bileşenler (kat planı, bilet, gün şeridi, mekân kartı…)
├── Domain/           Saf iş kuralları: müsaitlik, rezervasyon yaşam döngüsü, QR doğrulama, hava önerisi
├── Data/             SwiftData kayıtları, repository'ler, örnek veri ve doluluk simülasyonu
├── Services/         Kimlik (AuthService, şifre özeti, Anahtar Zinciri, Apple), hava durumu (GET), bildirimler, QR üretici
└── Scenes/<Özellik>/ Router, ViewModel(+Interface), View, ViewController
    └── Reserve/
        ├── Network/  ReservationSyncEndpoint, ReservationSyncRequest (POST)
        └── Model/    İstek gövdesi / yanıt ve ekran modelleri
NestoNetwork/         Ayrı Swift paketi: Domain, EndpointProtocol, Request, HTTPMethod,
                      ClientProtocol, Client, NetworkError (+ birim testleri)
NestoTests/           Swift Testing birim testleri
```

Paketin adı `NestoNetwork`'tür, çünkü `Network` adı Apple'ın `Network.framework`'ü ile çakışır.

### Liquid Glass ve iOS sürüm uyumu

En düşük sürüm **iOS 17.0**. iOS 26 ve üzerinde `glassEffect`, `GlassEffectContainer`,
`.buttonStyle(.glassProminent / .glass)` kullanılır. Daha eski sürümlerde aynı bileşenler
`ultraThinMaterial` ile çizilir. Seçim tek bir yerde, `DesignSystem/Modifiers/GlassModifiers.swift`
ve `NestoButton` içinde `#available(iOS 26.0, *)` ile yapılır. Ekranlar bu ayrımı bilmez.

## 5. Hesap, güvenlik ve KVKK

Hesaplar şimdilik **cihazda** tutulur (Android sürümünde de giriş sistemi yoktu). Kimlik işlemleri
`AuthServiceProtocol` arkasındadır; gerçek bir sunucuya (ör. Supabase) geçerken yalnızca bu
protokolü uygulayan sınıf değişir, ekranlar değişmez.

- **Şifre saklanmaz.** Yalnızca rastgele tuzlu **PBKDF2-HMAC-SHA256** özeti (600.000 tur) tutulur ve
  özet SwiftData'da değil **iOS Anahtar Zinciri**'ndedir (`WhenUnlockedThisDeviceOnly`).
- **Şifre kuralları**: en az 8 karakter, büyük harf, küçük harf, rakam, özel karakter, boşluk yok.
  Kurallar yazarken tek tek işaretlenir (`Domain/Auth/PasswordPolicy.swift`).
- **Hatalı giriş**: Mesaj e-postanın mı şifrenin mi yanlış olduğunu söylemez. 5 hatalı denemeden
  sonra o e-posta 30 saniye kilitlenir.
- **Hesaplar birbirinden ayrıdır**: Her rezervasyon bir hesaba aittir. Aynı telefondaki başka bir
  hesabın rezervasyonu listede görünmez ama o masayı dolu gösterir. Cihazda açılan ilk hesap,
  güncellemeden önce kaydedilmiş verileri devralır.
- **Apple ile giriş**: Apple adı ve e-postayı yalnızca ilk girişte verir; sonraki girişlerde aynı
  hesap Apple kimliğinden bulunur. Apple'ın doğruladığı e-posta mevcut bir hesaba aitse hesap
  Apple'a bağlanır. Kullanıcı Ayarlar'dan izni geri alırsa uygulama öne gelince oturum kapanır.
- **KVKK**: Kayıtta aydınlatma metni kutusu önceden işaretli gelmez; metin okunup "Okudum, anladım"
  denince işaretlenir. Onaylanan metnin sürümü ve tarihi hesapta saklanır ve profilde görünür.
  Profilden **hesap silinebilir** (KVKK m.11 ve App Store kuralı 5.1.1(v)): hesap, rezervasyonlar,
  tercihler, şifre özeti ve bekleyen hatırlatıcılar silinir. Aydınlatma metni bir ders projesi için
  hazırlanmış taslaktır; gerçek bir hizmette hukukçu onayından geçmelidir.

### Roller ve yönetici hesabı

Üç rol vardır: **kullanıcı**, **işletme sahibi** ve **yönetici**. Giriş ekranının üstünde
**Kullanıcı / İşletme / Yönetici** seçimi vardır; her hesap yalnızca kendi rolünün girişinden girer.
Yönetim paneli web'de değil, uygulamanın içindedir.

| Rol | Sekmeler | Yapabildikleri |
|---|---|---|
| Kullanıcı | Ana sayfa, Keşfet, Rezervasyonlar, Profil | Masa seçer, rezervasyon yapar, QR ile giriş yapar |
| İşletme sahibi | İşletmem, Profil | Kendi firmasının bugünkü rezervasyonlarını görür, firmasını düzenler ve siler |
| Yönetici | Yönetim, Profil | Firma ekler, her firmayı düzenler ve siler, sahip atar |

| | |
|---|---|
| Yönetici e-postası | `yonetici@nesto.app` |
| Yönetici şifresi | `NestoPanel!5602` |

- Yönetici hesabı kodda tanımlıdır (`Domain/Auth/AdminAccount.swift`) ve her açılışta hazırlanır.
  Kodda şifrenin kendisi değil, yalnızca PBKDF2 özeti vardır. Şifre yalnızca bu README'de, ekip için yazılıdır.
- Kayıt olan herkes **kullanıcı**dır; yeni yönetici açılamaz. Önceki sürümde yönetici olmuş hesaplar
  açılışta kullanıcıya, bir mekânın sahibiyse işletme sahibine döner.
- Yönetici bir firmaya sahip e-postası atayınca o hesap **işletme sahibi** olur; bundan sonra
  **İşletme** girişinden girer. İşletme sahibi ve yönetici masa seçme ekranlarını görmez.
- Firma düzenlemede ad, semt, adres, tür ve saatler değişir; masalar, kat planı ve giriş kodu korunur.
- Yaklaşan ya da süren rezervasyonu olan firma silinemez. Silinen firma listelerden kalkar,
  geçmiş rezervasyon kayıtları silinir; kaydı tutulduğu için örnek firma bir sonraki açılışta geri gelmez.
- Yetki ekranda değil servis katmanında (`Services/Admin/VenueManagementService.swift`) denetlenir;
  rol her işlemde veritabanından yeniden okunur.

> **Apple ile giriş için not:** Bu özellik yalnızca ücretli Apple Developer hesabıyla imzalanan
> uygulamada uçtan uca çalışır. Simülatör derlemesinde yetki (`Nesto.entitlements`) eklidir ve
> Apple'ın giriş penceresi açılır; simülatörde Ayarlar'dan bir Apple hesabıyla oturum açılması gerekir.
> Gerçek cihazda ücretli hesapla denemek için Xcode'da **Signing & Capabilities → + Capability →
> Sign in with Apple** eklenmelidir. Ücretsiz (Personal Team) hesap bu yetkiyi desteklemez; bu yüzden
> cihaz derlemesine varsayılan olarak eklenmedi, aksi hâlde uygulama telefona yüklenemezdi.

## 6. API'ler

| İstek | Uç nokta | Nerede |
|---|---|---|
| GET hava durumu | `https://api.open-meteo.com/v1/forecast?latitude=…&longitude=…&current=temperature_2m,weather_code,is_day` | `Services/Weather` (ana sayfa ve mekân detayı ortak kullanır) |
| POST rezervasyon | `https://dummyjson.com/todos/add` | `Scenes/Reserve/Network` |
| GET / POST / PATCH ortak rezervasyon | `https://<proje>.supabase.co/rest/v1/reservations` | `Services/Shared` |

Open-Meteo ve DummyJSON anahtar istemez. DummyJSON isteği gerçekten gönderir ve bir kimlik döndürür; bu kimlik
yerel kayda `remoteId` olarak eklenir. Ama sunucu kaydı saklamaz, yani bu bir **sahte arka uçtur**.

### Telefonlar arası ortak rezervasyon (Supabase)

Rezervasyonun masa, saat ve durum bilgisi Supabase'deki tek bir `reservations` tablosunda da tutulur.
Böylece bir telefonda yapılan rezervasyon diğer telefonlarda masayı dolu gösterir, işletme paneli başka
telefonlardan gelen rezervasyonları görür ve iptal edilen masa her yerde boşalır.

- **Çift rezervasyonu veritabanı engeller.** Tablodaki `no_double_booking` kısıtı aynı masada çakışan aktif
  rezervasyonu reddeder (Postgres hatası `23P01`). İki telefon aynı anda denese bile yalnızca biri kazanır;
  uygulama diğerine "Bu saatler az önce doldu" der.
- **Mimari değişmedi.** Ekranlar ve ViewModel'ler aynı; yalnızca `SwiftDataReservationRepository`'ye isteğe bağlı
  bir `SharedReservationStoreProtocol` verildi. İstekler yine `NestoNetwork` paketiyle gider (`Domain.supabase`).
- **Hesaplar paylaşılmaz.** Giriş, kayıt, şifre özetleri ve kişisel bilgiler yalnızca telefonda kalır. Tabloda ad,
  e-posta ya da hesap kimliği yoktur; yalnızca rezervasyon kimliği, mekân, masa, saat ve durum vardır.
- **İnternet yoksa** uygulama yalnızca telefondaki veriyle çalışmaya devam eder.
- **Sınır:** Ortak tablo örnek mekânlar için çalışır; yöneticinin eklediği firmalar yalnızca o telefonda vardır.
- **Güvenlik notu (demo):** Uygulamada yalnızca herkese açık (publishable) anahtar vardır. Tablo herkese okuma,
  ekleme ve güncelleme izni verir (RLS politikaları açık); silme izni yoktur. Gerçek bir üründe yazma işlemleri
  kimlik doğrulamalı kullanıcıya bağlanmalıdır.

Mekânlar ve doluluklar Android sürümündeki gibi **örnek veridir** ve uygulamada açıkça belirtilir.

## 7. Özgün özellikler

1. **Lambalı kat planı**: Masa seçilince salon kararır ve yalnızca o masanın lambası yanar (her masa için ayrı ışık görseli).
2. **Havaya göre masa önerisi**: Open-Meteo verisiyle yağmurda sessiz ve lambalı masa, güneşli günde pencere kenarı önerilir. Öneriye dokununca Keşfet bu filtreyle açılır.
3. **QR ile giriş ve gelinmedi kuralı**: Giriş 15 dakika önce açılır, 30 dakika sonra kapanır. Giriş yapılmayan rezervasyon kendiliğinden "Gelinmedi" olur ve masa başkalarına açılır.
4. **Tercih sıralı masalar**: Profildeki masa tercihlerine uyan masalar listede en üstte, "Tercihlerine uyuyor" etiketiyle gösterilir.
5. **Gün şeridi**: Masanın günü tek bir şeritte görünür: dolu saatler koyu, seçimin lamba sarısıdır.
6. **Çalışma özeti**: Tamamlanan oturum sayısı, masa başında geçen süre, katılım oranı ve en sık gidilen mekân.
7. **Canlı oturum ve erken bitirme cezası**: QR okutulunca oturum ekranı açılır, süre azaldıkça lambanın ışık çizgisi kısalır. Erken kalkmak isteyene kalan süre ve ceza önceden gösterilip onay sorulur: başlanan her 30 dakikalık kalan süre için 20 TL. Masa hemen başkalarına açılır. Kural `Domain/EarlyLeavePolicy` içindedir; uygulama **ödeme almaz**, ceza yalnızca rezervasyona işlenir.

## 8. Android sürümüyle uyum

Swift kodu Android'de çalışmaz. Uyum **veri ve davranış** düzeyindedir:

- Aynı 6 mekân, masalar, çalışma saatleri ve görseller kullanılır.
- Örnek doluluklar aynı algoritmayla (FNV-1a) üretilir. `OccupancyParityTests`, Android'deki
  TypeScript kodunu JavaScriptCore'da çalıştırıp iki haftalık bütün dolulukların bit düzeyinde
  aynı olduğunu doğrular.
- Rezervasyon durumları (`pending`, `confirmed`, `checked_in`, `completed`, `cancelled`, `no_show`),
  30 dakika toleransı ve çakışma kuralı iki sürümde aynıdır.
- Oturum ekranı, canlı sayaç ve erken bitirme cezası şimdilik yalnızca iOS sürümündedir.

## 9. Kod düzeni

- Her dosya `// MARK: -` bölümleriyle ayrılır (Properties, Init, Lifecycle, Actions, Loading…).
  Xcode'daki `swift-mark` snippet'ıyla eklenir.
- Closure'larda `[weak self]` ve `guard let self else { return }` kalıbı kullanılır
  (`weakself` / `guardself` snippet'ları).
- Uygulama hedefi `MainActor` varsayılan izolasyonla derlenir. Ağ modelleri ve saf alan tipleri
  `nonisolated` işaretlidir. Derleme **uyarısızdır**.

## 10. Çalıştırma ve test

Xcode 26 ile `Nesto.xcodeproj` dosyasını açıp **Nesto** şemasını çalıştırın. Komut satırından:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Nesto.xcodeproj -scheme Nesto -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

```bash
cd NestoNetwork && swift test
```

Simülatörde kamera yoktur. QR ekranında kodu elle yazın, örneğin `NESTO-SATIR`.
Her mekânın kodu, detay ekranının altındaki "Giriş kodu" bölümünde görünür.

| Kontrol | Durum |
|---|---|
| Uygulama birim testleri (49) | Geçti, iOS 26.5 simülatörü |
| NestoNetwork testleri (6) | Geçti, `swift test` |
| Derleme | iOS 26.5 ve iOS 17.4 simülatörü, uyarısız |
| Simülatörde elle deneme | Ana sayfa → Keşfet → Detay → Masa → Saat → Rezervasyon (POST yanıtı alındı) → Rezervasyonlarım (iptal, sil) → Profil → QR (elle kod) |
| Simülatörde hesap akışı | Kayıt (alan hataları, şifre kuralları, KVKK metni ve onayı) → çıkış → hatalı şifre → giriş → ad düzenleme → hesabı silme |
| Apple ile giriş | Apple penceresi açılıyor; Apple hesabıyla uçtan uca giriş **denenmedi** (ücretli geliştirici hesabı ve simülatörde Apple hesabı gerekir). Hesap tarafı birim testlerle doğrulandı |
| Gerçek cihazda kamera ile QR okuma | Denendi: iPhone 17, iOS 27.2.1. Mekân kodu kamerayla okutuldu, rezervasyona giriş yapıldı |

## 11. Rapor için notlar

### Yapay zekâ kullanımı

Ödev, raporda yapay zekânın nasıl kullanıldığının dürüstçe belirtilmesini istiyor. Bu iOS sürümünün
kodu **Claude Code (Anthropic)** ile, ekip üyelerinin verdiği mimari kurallara göre üretildi:
MVVM-R, CartMVVMV2'deki Network paketi ve Base yapıları, scene klasörleri, MARK kullanımı.
Raporda aşağıdakileri kendi sözlerinizle doldurun:

- **Amaç**: Android sürümünü mimariye oturtarak iOS'a taşımak, API ve test eklemek.
- **Doğrudan kullanılan çıktılar**: …
- **Ekibin kendisinin yazdığı ya da değiştirdiği kısımlar**: …
- **Ekibin doğruladığı kısımlar**: Simülatörde akışlar, kurallar, sunum öncesi gerçek cihazda kamera.

### Üye katkıları

| Üye | Katkı |
|---|---|
| … | … |
