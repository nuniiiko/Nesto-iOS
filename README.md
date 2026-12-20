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

## 2. Ekranlar (Android sürümündeki 7 ekran ve QR ile giriş)

| Ekran | Scene klasörü | Ne yapar |
|---|---|---|
| Ana sayfa | `Scenes/Home` | Sıradaki masan, havaya göre masa önerisi, mekânlar, öne çıkan mekânın kat planı |
| Keşfet | `Scenes/Discover` | Arama, tür ve masa özelliği filtresi, mekân listesi |
| Mekân detayı | `Scenes/VenueDetail` | Galeri, hava, kat planı, özellikler, çalışma saatleri, giriş QR kodu |
| Masa seçimi | `Scenes/Tables` | Lambalı kat planı, tercih sıralı masa listesi |
| Saat seçimi / rezervasyon | `Scenes/Reserve` | 14 günlük takvim, gün şeridi, başlangıç/bitiş seçimi, **POST** ile senkron |
| Rezervasyonlarım | `Scenes/Reservations` | Yaklaşan/geçmiş, saat değiştir, iptal, kaydırarak sil |
| Profil | `Scenes/Profile` | Ad düzenleme, masa tercihleri, çalışma özeti, bildirim izni |
| QR ile giriş | `Scenes/CheckIn` | Kamera ile QR okuma, kamerasız cihazda kodu elle yazma |

## 3. Ödev gereksinimleri nerede karşılanıyor

| Gereksinim | Karşılığı |
|---|---|
| En az 3 işlevsel ekran | 8 ekran (yukarıdaki tablo) |
| Kalıcı veri | **SwiftData** (`Data/Persistence`): rezervasyonlar ve profil, uygulama kapansa da kalır |
| Ekleme / silme / güncelleme / listeleme | Rezervasyon ekle (`create`), saat değiştir (`reschedule`), iptal (`cancel`), sil (`delete`), listele (`reservations`); profil adı ve tercihleri güncelle |
| Cihaz özelliği | **Kamera** (AVFoundation QR okuyucu) ve **bildirimler** (UserNotifications: başlamadan 30 dk önce ve girişi unutursan 10 dk sonra) |
| API kullanımı | **GET**: Open-Meteo anlık hava durumu. **POST**: rezervasyonun sunucuya bildirilmesi (DummyJSON) |
| En az 3 özgün özellik | Bölüm 6 |

## 4. Mimari: MVVM-R

```
          ┌──────────── createModule() ────────────┐
          ▼                                         │
 Router ──► ViewModel ──► View (SwiftUI) ──► ViewController (UIHostingController)
   ▲           │                                     │
   │           └── dependencies (repository, servis) │
   └──────────────── setViewController ──────────────┘
```

- **`Base/BaseRouter`**: `push`, `present`, `pop`, `popToRoot`, `dismiss`. `viewController` referansı
  `weak` tutulur. Geçişler protokollerle paylaşılır (`VenueDetailRoutable`, `TablesRoutable`,
  `ReserveRoutable`, `CheckInRoutable`, `TabRoutable`). Bir geçiş tek bir yerde yazılır, ona
  ihtiyaç duyan her router protokole uyarak aynı kodu kullanır.
- **`Base/BaseViewModel<R: RouterProtocol>`**: Router enjeksiyonu, yaşam döngüsü (`viewDidLoad`,
  `viewWillAppear`), Combine abonelikleri ve tek bir `load(...)` yardımcısı içerir. Bu yardımcı
  yükleniyor / yüklendi / hata durumlarını `ViewState` olarak üretir; her ekranda tekrar yazılmaz.
- **`Base/BaseViewController<Content, ViewModel>`**: SwiftUI görünümünü `UIHostingController` ile sarar.
  Başlık, büyük başlık ve sekme çubuğunu gizleme ayarlarını yapar, yaşam döngüsünü view model'e iletir.
- **View'lar generic**: `HomeView<ViewModel: HomeViewModelInterface>`. View somut sınıfı değil,
  `...ViewModelInterface` protokolünü tanır.
- **Navigasyon her zaman router üzerinden gider.** View'larda `NavigationLink` yoktur. Uygulama
  `UITabBarController` → `UINavigationController` kökünden açılır (`Application/`).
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
├── Services/         Hava durumu (GET), bildirimler, QR üretici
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

## 5. API'ler

| İstek | Uç nokta | Nerede |
|---|---|---|
| GET hava durumu | `https://api.open-meteo.com/v1/forecast?latitude=…&longitude=…&current=temperature_2m,weather_code,is_day` | `Services/Weather` (ana sayfa ve mekân detayı ortak kullanır) |
| POST rezervasyon | `https://dummyjson.com/todos/add` | `Scenes/Reserve/Network` |

İki servis de anahtar istemez. DummyJSON isteği gerçekten gönderir ve bir kimlik döndürür; bu kimlik
yerel kayda `remoteId` olarak eklenir. Ama sunucu kaydı saklamaz, yani bu bir **sahte arka uçtur**.
Gerçek bir arka uca (ör. Supabase) geçerken yalnızca `Domain` ve endpoint `path` değeri değişir.

Mekânlar ve doluluklar Android sürümündeki gibi **örnek veridir** ve uygulamada açıkça belirtilir.

## 6. Özgün özellikler

1. **Lambalı kat planı**: Masa seçilince salon kararır ve yalnızca o masanın lambası yanar (her masa için ayrı ışık görseli).
2. **Havaya göre masa önerisi**: Open-Meteo verisiyle yağmurda sessiz ve lambalı masa, güneşli günde pencere kenarı önerilir. Öneriye dokununca Keşfet bu filtreyle açılır.
3. **QR ile giriş ve gelinmedi kuralı**: Giriş 15 dakika önce açılır, 30 dakika sonra kapanır. Giriş yapılmayan rezervasyon kendiliğinden "Gelinmedi" olur ve masa başkalarına açılır.
4. **Tercih sıralı masalar**: Profildeki masa tercihlerine uyan masalar listede en üstte, "Tercihlerine uyuyor" etiketiyle gösterilir.
5. **Gün şeridi**: Masanın günü tek bir şeritte görünür: dolu saatler koyu, seçimin lamba sarısıdır.
6. **Çalışma özeti**: Tamamlanan oturum sayısı, masa başında geçen süre, katılım oranı ve en sık gidilen mekân.

## 7. Android sürümüyle uyum

Swift kodu Android'de çalışmaz. Uyum **veri ve davranış** düzeyindedir:

- Aynı 6 mekân, masalar, çalışma saatleri ve görseller kullanılır.
- Örnek doluluklar aynı algoritmayla (FNV-1a) üretilir. `OccupancyParityTests`, Android'deki
  TypeScript kodunu JavaScriptCore'da çalıştırıp iki haftalık bütün dolulukların bit düzeyinde
  aynı olduğunu doğrular.
- Rezervasyon durumları (`pending`, `confirmed`, `checked_in`, `completed`, `cancelled`, `no_show`),
  30 dakika toleransı ve çakışma kuralı iki sürümde aynıdır.

## 8. Kod düzeni

- Her dosya `// MARK: -` bölümleriyle ayrılır (Properties, Init, Lifecycle, Actions, Loading…).
  Xcode'daki `swift-mark` snippet'ıyla eklenir.
- Closure'larda `[weak self]` ve `guard let self else { return }` kalıbı kullanılır
  (`weakself` / `guardself` snippet'ları).
- Uygulama hedefi `MainActor` varsayılan izolasyonla derlenir. Ağ modelleri ve saf alan tipleri
  `nonisolated` işaretlidir. Derleme **uyarısızdır**.

## 9. Çalıştırma ve test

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
| Uygulama birim testleri (21) | Geçti, iOS 26.5 simülatörü |
| NestoNetwork testleri (6) | Geçti, `swift test` |
| Derleme | iOS 26.5 ve iOS 17.4 simülatörü, uyarısız |
| Simülatörde elle deneme | Ana sayfa → Keşfet → Detay → Masa → Saat → Rezervasyon (POST yanıtı alındı) → Rezervasyonlarım (iptal, sil) → Profil → QR (elle kod) |
| Gerçek cihazda kamera ile QR okuma | **Denenmedi** (simülatörde kamera yok) |

## 10. Rapor için notlar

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
