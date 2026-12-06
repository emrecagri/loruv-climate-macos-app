# Loruv Climate

[🇹🇷 Türkçe](#turkce) | [🇬🇧 English](#english)

<p align="center"><img src="Loruv%20Climate/Assets.xcassets/AppIcon.appiconset/icon-128%402x.png" width="120" alt="Loruv Climate icon"><br>Blog: https://emrecb.com/portfolio/loruv-climate-macos-app/</p>

<a id="turkce" name="turkce"></a>
## Türkçe

### Loruv Climate — macOS için Bluetooth sıcaklık ve nem takip uygulaması

Loruv Climate, LYWSD03MMC sıcaklık ve nem sensöründen alınan ölçümleri doğrudan macOS menü çubuğunda gösteren yerel bir masaüstü uygulamasıdır. Swift ve SwiftUI ile geliştirilen uygulama, CoreBluetooth aracılığıyla sensörle iletişim kurar. Ölçümleri görüntülemek için ayrı bir mobil uygulama, internet bağlantısı veya bulut hesabı gerektirmez.

Projenin amacı, ortam sıcaklığını ve bağıl nemi günlük çalışma akışını kesintiye uğratmadan takip edebilmek ve sensörün pil tüketimini sürekli bağlantı yerine ihtiyaç anında ölçüm yaparak sınırlamaktır.

## Ekran Görüntüleri

<table>
  <tr>
    <td><img src="assets/tr/1.png" width="100%" alt="Loruv Climate 1"></td>
    <td><img src="assets/tr/2.png" width="100%" alt="Loruv Climate 2"></td>
    <td><img src="assets/tr/3.png" width="100%" alt="Loruv Climate 3"></td>
  </tr>
  <tr>
    <td><img src="assets/tr/4.png" width="100%" alt="Loruv Climate 4"></td>
    <td><img src="assets/tr/5.png" width="100%" alt="Loruv Climate 5"></td>
    <td><img src="assets/tr/6.png" width="100%" alt="Loruv Climate 6"></td>
  </tr>
  <tr>
    <td><img src="assets/tr/7.png" width="100%" alt="Loruv Climate 7"></td>
    <td><img src="assets/tr/8.png" width="100%" alt="Loruv Climate 8"></td>
    <td><img src="assets/tr/9.png" width="100%" alt="Loruv Climate 9"></td>
  </tr>
</table>

### Özellikler

- Menü çubuğunda sıcaklık, nem veya her iki değeri birlikte görüntüleme.
- Celsius (°C) ve Fahrenheit (°F) birim seçenekleri.
- Yakındaki uyumlu sensörleri Bluetooth LE ile tarama, kaydetme, adlandırma ve seçme.
- Birden fazla sensörü yönetme; aynı anda yalnızca seçili sensörden ölçüm alma.
- Manuel ölçüm ve 1 dakika ile 6 saat arasında seçilebilir otomatik ölçüm aralıkları.
- Ölçüm sonrasında bağlantıyı kapatan, sürekli Bluetooth bağlantısı gerektirmeyen çalışma modeli.
- Tahmini pil yüzdesi, ölçülen pil voltajı, son kayıtlı sinyal seviyesi ve ölçüm zamanları.
- Bağlantı durumunun gösterilmesi ve zaman aşımı yönetimi.
- Sistem diline göre Türkçe ve İngilizce arayüz; sistemin açık/koyu görünümüne uyum.
- macOS 26 ve üzerindeki uygun arayüz bileşenlerinde Liquid Glass desteği.
- İsteğe bağlı oturum açılışında başlatma ve Dock simgesi olmadan menü çubuğunda çalışma.
- Harici yazılım paketi gerektirmeyen yerel ölçüm iş akışı.

### Teknik altyapı

| Teknoloji | Kullanım amacı |
| --- | --- |
| Swift | Uygulama mantığı ve veri işleme |
| SwiftUI | Menü çubuğu, ayarlar ve kullanıcı arayüzleri |
| AppKit | Pencere ve uygulama yaşam döngüsü yönetimi |
| CoreBluetooth | Bluetooth LE tarama, bağlantı ve GATT verisi okuma |
| ServiceManagement | Oturum açılışında başlatma |
| UserDefaults / AppStorage | Cihaz kayıtları ve kullanıcı tercihleri |
| String Catalog (.xcstrings) | Türkçe ve İngilizce yerelleştirme |

### Nasıl çalışır?

Uygulama önce yakındaki LYWSD03MMC sensörlerini tarar. Kullanıcı sensörü kaydedip seçtikten sonra manuel veya zamanlanmış ölçüm başlatabilir. Sensörden gelen beş baytlık GATT verisi sıcaklık, bağıl nem ve pil voltajına dönüştürülür. Ölçüm tamamlandığında bağlantının kapatılması hedeflenir; alınan son ölçüm menü çubuğunda gösterilir. Tarama için 10 saniye, ölçüm için 15 saniye zaman aşımı uygulanır; bağlantının kapanması ayrı bir işlem olarak yönetilir.

### Sistem gereksinimleri ve kurulum

- Hedef işletim sistemi: macOS 14 Sonoma veya üzeri (Liquid Glass için macOS 26 veya üzeri).
- Kaynak kodu derlemek için Xcode 26 veya üzeri.
- Bluetooth LE erişimi ve desteklenen BLE GATT veri biçimini kullanan LYWSD03MMC sensörü.

1. GitHub deposundan kaynak kodu indirin (**Code → Download ZIP**) veya depoyu klonlayın.
2. `Loruv Climate.xcodeproj` dosyasını Xcode ile açın.
3. Gerekirse **Signing & Capabilities** bölümünde yerel çalıştırma için imzalama ayarlarını düzenleyin. App Sandbox ve Bluetooth yetkisini açık bırakın.
4. Hedef olarak **My Mac** seçin ve `⌘R` ile çalıştırın.
5. Bluetooth izni istendiğinde izin verin, sensörü tarayın ve kaydedin.

### Gizlilik ve sınırlamalar

Sensör kayıtları ve kullanıcı tercihleri cihazda saklanır; son ölçümler uygulama belleğinde tutulur. Ölçüm işlemi için bulut servisi veya internet bağlantısı kullanılmaz. Uygulama içindeki web sitesi bağlantısı varsayılan tarayıcıyı açar.

Pil yüzdesi CR2032 voltajından elde edilen yaklaşık bir değerdir. Özel firmware ve Zigbee sürümleri için uyumluluk garanti edilmez. Mac uyku modundayken otomatik ölçümler garanti edilmez; firmware sürümü okunmaz ve geçmiş ölçüm arşivi tutulmaz. macOS 14+ proje hedefidir; tüm sürümlerde ve donanımlarda doğrulanmış uyumluluk iddiası değildir.

### Proje bilgileri

**Sürüm:** 1.1  
**Platform:** macOS  
**Geliştirici:** Emre Çağrı Başgül — Loruv  
**Web sitesi:** [loruv.com](https://loruv.com)  
**Sürüm notları:** [CHANGELOG.md](CHANGELOG.md)

Loruv tarafından geliştirilen bağımsız bir projedir. Herhangi bir sensör üreticisiyle resmi ortaklığı, onayı veya bağlantısı yoktur. Model kodu yalnızca teknik uyumluluğu belirtir.

[English bölümüne geç](#english)

---

<a id="english" name="english"></a>
## English

### Loruv Climate — Bluetooth temperature and humidity monitor for macOS

Loruv Climate is a native desktop application that displays readings from the LYWSD03MMC temperature and humidity sensor directly in the macOS menu bar. Built with Swift and SwiftUI, it communicates with the sensor through CoreBluetooth. No separate mobile app, internet connection, or cloud account is required to retrieve measurements.

The project aims to make ambient temperature and relative humidity accessible without interrupting the user's daily workflow, while limiting sensor battery consumption by measuring on demand rather than maintaining a permanent connection.

### Features

- Display temperature, humidity, or both in the menu bar.
- Celsius (°C) and Fahrenheit (°F) unit options.
- Discover, save, rename, and select nearby compatible sensors using Bluetooth LE.
- Manage multiple sensors while measuring from only the selected sensor at a time.
- Manual measurements and configurable automatic intervals from 1 minute to 6 hours.
- A measurement cycle designed to disconnect after each reading instead of maintaining a permanent Bluetooth connection.
- Estimated battery percentage, measured battery voltage, last recorded signal strength, and measurement timestamps.
- Connection status feedback and timeout handling.
- Turkish and English localization based on the system language, with automatic light and dark appearance.
- Liquid Glass support for applicable interface components on macOS 26 and later.
- Optional launch at login and menu bar operation without a Dock icon.
- Local measurement workflow with no external software packages required.

### Technical stack

| Technology | Purpose |
| --- | --- |
| Swift | Application logic and data processing |
| SwiftUI | Menu bar, settings, and user interfaces |
| AppKit | Window and application lifecycle management |
| CoreBluetooth | Bluetooth LE discovery, connections, and GATT data retrieval |
| ServiceManagement | Launch at login |
| UserDefaults / AppStorage | Saved devices and user preferences |
| String Catalog (.xcstrings) | Turkish and English localization |

### How it works

The application first discovers nearby LYWSD03MMC sensors. After saving and selecting a sensor, the user can initiate manual or scheduled measurements. The five-byte GATT payload is decoded into temperature, relative humidity, and battery voltage. The application is designed to disconnect after the measurement and display the latest reading in the menu bar. Discovery uses a 10-second timeout and measurement uses a 15-second timeout; disconnection is managed separately.

### System requirements and installation

- Target operating system: macOS 14 Sonoma or later (macOS 26 or later for Liquid Glass).
- Xcode 26 or later to build from source.
- Bluetooth LE access and a LYWSD03MMC sensor using the supported BLE GATT data format.

1. Download the source code (**Code → Download ZIP**) or clone the repository.
2. Open `Loruv Climate.xcodeproj` in Xcode.
3. If necessary, configure local signing under **Signing & Capabilities**. Keep App Sandbox and Bluetooth access enabled.
4. Select **My Mac** as the destination and press `⌘R`.
5. Grant Bluetooth access when prompted, discover the sensor, and save it.

### Privacy and limitations

Saved devices and user preferences are stored locally, while recent measurements are retained in application memory. The measurement workflow does not use an internet connection or cloud service. The website link inside the app opens the default browser.

Battery percentage is an approximate estimate based on CR2032 voltage. Compatibility with custom firmware and Zigbee variants is not guaranteed. Scheduled measurements are not guaranteed while the Mac is asleep. Firmware version retrieval and historical measurement archives are not implemented. macOS 14+ is the deployment target, not a claim of verified compatibility across all versions and hardware.

### Project information

**Version:** 1.1  
**Platform:** macOS  
**Developer:** Emre Çağrı Başgül — Loruv  
**Website:** [loruv.com](https://loruv.com)  
**Release notes:** [CHANGELOG.md](CHANGELOG.md)

An independent project developed by Loruv. It is not affiliated with, endorsed by, or sponsored by any sensor manufacturer. The model identifier is provided solely to describe technical compatibility.

[Back to Turkish](#turkce)
