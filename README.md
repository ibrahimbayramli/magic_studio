# Magic Studio

macOS için yerel (SwiftUI) Magic Mouse kontrol uygulaması.

![Simge](assets/icon.png)

## Özellikler

- **Genel Bakış**: Bağlı Magic Mouse'un adı, modeli, bağlantı durumu, pil seviyesi, sinyal gücü
  ve yazılım sürümü. Uygulama açıkken macOS fareyi güncellerse bildirim gösterilir.
- **Hareketler**: Sistem Ayarları'ndaki Magic Mouse seçeneklerini doğrudan değiştirir:
  ikincil tıklama, akıllı yakınlaştırma, Mission Control, sayfalar / tam ekran uygulamalar arasında
  kaydırma, doğal kaydırma, momentum, yatay kaydırma, imleç ve kaydırma hızı.
- **Test Alanı**: Kaydırmayı (momentum dahil), tıklamaları ve Akıllı Yakınlaştırma dokunuşunu
  canlı olarak görselleştirir.
- **Türkçe / İngilizce**: varsayılan olarak sistem dilini kullanır; Ayarlar (⌘,) penceresinden değiştirilebilir.
- **Açık / koyu tema ve vurgu rengi**: sistemi izler; Ayarlar penceresinden sabitlenebilir.

Uygulamada sabit bir cihaz bilgisi yoktur: Magic Mouse her açılışta Bluetooth ve IOKit
üzerinden bulunur, bu yüzden hangi Mac'te çalışırsa oradaki fareyi gösterir.

## Kurulum

1. [Releases](https://github.com/ibrahimbayramli/magic_studio/releases) sayfasından son sürümün
   `MagicStudio-0.0.x.zip` dosyasını indirin ve açın.
2. `Magic Studio.app` dosyasını **Uygulamalar** klasörüne taşıyın.
3. Uygulama Apple tarafından imzalanmadığı için ilk açılışta macOS uyarı verir. Uygulamaya sağ tıklayıp
   **Aç**'ı seçin veya Terminal'de şunu çalıştırın:

   ```bash
   xattr -cr "/Applications/Magic Studio.app"
   ```

## Sürümler

`main` dalına yapılan her push, GitHub Actions ile otomatik olarak yeni bir sürüm oluşturur:
`0.0.1`, `0.0.2`, `0.0.3`… Uygulama Apple Silicon ve Intel Mac'ler için derlenir ve
Releases sayfasına eklenir (bkz. `.github/workflows/release.yml`).

## Gereksinimler

- macOS 14 (Sonoma) veya üzeri
- Xcode veya Xcode Command Line Tools (Swift 5.10+)

## Derleme ve çalıştırma

```bash
swift run -c release        # doğrudan çalıştır
./build-app.sh              # "Magic Studio.app" paketini oluştur
open "Magic Studio.app"
```

Xcode ile açmak için: `open Package.swift`

## Nasıl çalışır?

- Ayarlar `defaults` ile `com.apple.AppleMultitouchMouse`,
  `com.apple.driver.AppleBluetoothMultitouch.mouse` ve `NSGlobalDomain` alanlarına yazılır,
  ardından `activateSettings -u` ile anında uygulanmaya çalışılır. Bazı değişiklikler için
  farenin kapatılıp açılması veya oturumun yeniden açılması gerekebilir.
- Cihaz adı ve sinyal `system_profiler SPBluetoothDataType` ile, pil / model / sürüm IOKit ile okunur.
- Apple, Magic Mouse yazılım güncellemelerini uygulamalara açmaz; güncellemeler fare Mac'e
  bağlıyken macOS tarafından otomatik olarak yüklenir.

## Proje yapısı

```
.github/workflows/release.yml   Her push'ta sürüm + derleme + Release
assets/                         Uygulama simgesi
build-app.sh                    .app paketini oluşturan betik
```


```
Sources/MagicStudio/
├── MagicStudioApp.swift        Uygulama girişi, pencere ve Ayarlar sahnesi
├── Model/
│   ├── AppSettings.swift       Dil ve görünüm tercihleri, L("tr", "en") yardımcı fonksiyonu
│   ├── DeviceMonitor.swift     Magic Mouse'u bulma (system_profiler + IOKit)
│   ├── MouseSettings.swift     Sistem fare ayarlarını okuma / yazma
│   └── Shell.swift             Komut çalıştırma yardımcısı
└── Views/
    ├── ContentView.swift       Kenar çubuğu ve sayfa geçişleri
    ├── OverviewView.swift      Genel Bakış
    ├── GesturesView.swift      Hareketler
    ├── PlaygroundView.swift    Test Alanı ve ham olay yakalama
    ├── SettingsView.swift      Ayarlar penceresi
    └── Components.swift        Fare çizimi, pil halkası, sinyal çubukları
```
