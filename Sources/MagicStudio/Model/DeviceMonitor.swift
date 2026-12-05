import Foundation
import IOKit
import Observation

/// Bağlı Magic Mouse hakkında okunan bilgiler.
struct MagicMouseInfo: Equatable {
    var name: String
    var connected: Bool
    var battery: Int?
    var rssi: Int?
    var firmware: String?
    var productID: Int?
    var onCable: Bool

    var modelName: String {
        switch productID {
        case 0x0269: return L("Magic Mouse (1. nesil)", "Magic Mouse (1st gen)")
        case 0x030D: return "Magic Mouse 2"
        case 0x0323: return "Magic Mouse (USB-C)"
        default: return "Magic Mouse"
        }
    }
}

/// Magic Mouse'u bulur ve bilgilerini 30 saniyede bir yeniler.
/// Hiçbir cihaz bilgisi sabit değildir; her Mac'te oradaki fare okunur.
@Observable
final class DeviceMonitor {
    private(set) var mouse: MagicMouseInfo?
    private(set) var loaded = false
    private(set) var isRefreshing = false
    /// Uygulama açıkken yazılım sürümü değişirse gösterilen bildirim
    var banner: String?

    private var timer: Timer?

    func start() {
        guard timer == nil else { return }
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let info = DeviceScanner.scan()
            DispatchQueue.main.async {
                guard let self else { return }
                if let old = self.mouse?.firmware, let new = info?.firmware, old != new {
                    self.banner = "\(L("Magic Mouse güncellendi:", "Magic Mouse updated:")) \(old) → \(new)"
                }
                self.mouse = info
                self.loaded = true
                self.isRefreshing = false
            }
        }
    }
}

// MARK: - Tarama

enum DeviceScanner {
    private static let magicMouseProductIDs = [0x0269, 0x030D, 0x0323]

    static func scan() -> MagicMouseInfo? {
        let bt = bluetoothMouse()
        let hid = hidService(matchingAddress: bt?.address)
        guard bt != nil || hid != nil else { return nil }

        let version = hid?["VersionNumber"] as? Int
        return MagicMouseInfo(
            name: bt?.name ?? "Magic Mouse",
            connected: bt?.connected ?? (hid != nil),
            battery: bt?.battery ?? (hid?["BatteryPercent"] as? Int),
            rssi: bt?.rssi,
            firmware: bt?.firmware ?? version.map(bcdVersion),
            productID: hid?["ProductID"] as? Int,
            onCable: (hid?["Transport"] as? String) == "USB"
        )
    }

    /// 0x0314 → "3.1.4"
    private static func bcdVersion(_ v: Int) -> String {
        String(format: "%x.%x.%x", v >> 8, (v >> 4) & 0xF, v & 0xF)
    }

    // MARK: Bluetooth (system_profiler)

    private struct BluetoothDevice {
        var name: String
        var address: String
        var connected: Bool
        var battery: Int?
        var rssi: Int?
        var firmware: String?
        var isMagicMouse: Bool
    }

    private static func bluetoothMouse() -> BluetoothDevice? {
        let r = runCommand("/usr/sbin/system_profiler", ["SPBluetoothDataType", "-json"])
        guard
            let json = try? JSONSerialization.jsonObject(with: r.output) as? [String: Any],
            let controllers = json["SPBluetoothDataType"] as? [[String: Any]]
        else { return nil }

        var found: [BluetoothDevice] = []
        for controller in controllers {
            for (key, connected) in [("device_connected", true), ("device_not_connected", false)] {
                guard let list = controller[key] as? [[String: Any]] else { continue }
                for entry in list {
                    for (name, value) in entry {
                        let p = value as? [String: Any] ?? [:]
                        let s = { (k: String) in p[k] as? String }
                        let minor = s("device_minorType") ?? ""
                        let vendor = s("device_vendorID") ?? ""
                        found.append(BluetoothDevice(
                            name: name,
                            address: s("device_address") ?? "",
                            connected: connected,
                            battery: s("device_batteryLevelMain").flatMap { Int($0.filter(\.isNumber)) },
                            rssi: s("device_rssi").flatMap { Int($0.trimmingCharacters(in: .whitespaces)) },
                            firmware: s("device_firmwareVersion"),
                            isMagicMouse: name.lowercased().contains("magic mouse")
                                || (minor == "Mouse" && vendor.contains("004C"))
                        ))
                    }
                }
            }
        }
        let mice = found.filter(\.isMagicMouse)
        return mice.first(where: \.connected) ?? mice.first
    }

    // MARK: IOKit (pil, ürün kimliği, sürüm, bağlantı türü)

    private static func hidService(matchingAddress address: String?) -> [String: Any]? {
        let services = registryProperties(className: "AppleDeviceManagementHIDEventService")
            .filter { ($0["Transport"] as? String).map { $0 != "FIFO" && $0 != "SPI" } ?? false }

        let normalize = { (a: String) in a.lowercased().filter(\.isHexDigit) }
        if let address, !address.isEmpty,
           let match = services.first(where: { ($0["DeviceAddress"] as? String).map(normalize) == normalize(address) }) {
            return match
        }
        // Kabloyla bağlıyken adres olmayabilir: bilinen Magic Mouse ürün kimliğine bak.
        return services.first {
            ($0["VendorID"] as? Int) == 76 && magicMouseProductIDs.contains($0["ProductID"] as? Int ?? -1)
        }
    }

    private static func registryProperties(className: String) -> [[String: Any]] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(className), &iterator) == KERN_SUCCESS else {
            return []
        }
        defer { IOObjectRelease(iterator) }

        var result: [[String: Any]] = []
        var service = IOIteratorNext(iterator)
        while service != 0 {
            var props: Unmanaged<CFMutableDictionary>?
            if IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
               let dict = props?.takeRetainedValue() as? [String: Any] {
                result.append(dict)
            }
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        return result
    }
}
