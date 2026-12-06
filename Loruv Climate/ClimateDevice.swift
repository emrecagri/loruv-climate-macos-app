import Foundation

struct ClimateDevice: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    let model: String
    var signalStrength: Int?
    var lastSeen: Date
}

struct ClimateReading: Codable {
    let temperature: Double
    let humidity: Int
    let batteryVoltage: Double
    let batteryPercentage: Int
    let timestamp: Date

    static func decode(_ data: Data, timestamp: Date = Date()) -> ClimateReading? {
        let b = Array(data)
        guard b.count == 5 else { return nil }
        let t = Double(Int16(bitPattern: UInt16(b[0]) | UInt16(b[1]) << 8)) / 100
        let h = Int(b[2])
        let v = Double(UInt16(b[3]) | UInt16(b[4]) << 8) / 1000
        guard (-40...85).contains(t), (0...100).contains(h), (1.8...3.6).contains(v) else { return nil }
        return ClimateReading(temperature: t, humidity: h, batteryVoltage: v,
            batteryPercentage: min(100, max(0, Int(((v - 2.1) * 100).rounded()))), timestamp: timestamp)
    }
}
