//
//  MenuBarView.swift
//  Loruv Climate
//
//  Created by Emre Çağrı Başgül on 5.12.2026.
//

import SwiftUI
import AppKit

// MARK: - Temperature Formatting

private func temperatureText(
    _ temperature: Double,
    fahrenheit: Bool
) -> String {

    let value = fahrenheit
        ? temperature * 9 / 5 + 32
        : temperature

    let formatted = value.formatted(
        .number.precision(.fractionLength(1))
    )

    return formatted + (fahrenheit ? "°F" : "°C")
}

// MARK: - Menu Bar Label

@MainActor
struct MenuBarLabel: View {

    @ObservedObject var bluetooth: BluetoothManager
    @ObservedObject var deviceStore: DeviceStore

    @AppStorage("loruv.climate.useFahrenheit")
    private var useFahrenheit = false

    @AppStorage("loruv.climate.menuBarDisplay")
    private var menuBarDisplay = "both"

    private var reading: ClimateReading? {
        guard let id = deviceStore.selectedDeviceID else {
            return nil
        }
        return bluetooth.reading(for: id)
    }

    private var labelText: String {
        let temperature = reading.map {
            temperatureText($0.temperature, fahrenheit: useFahrenheit)
        } ?? (useFahrenheit ? "—°F" : "—°C")

        let humidity = reading.map {
            (Double($0.humidity) / 100).formatted(.percent)
        } ?? "—%"

        switch menuBarDisplay {
        case "temperature":
            return temperature
        case "humidity":
            return humidity
        default:
            return "\(temperature) · \(humidity)"
        }
    }

    var body: some View {
        Text(verbatim: labelText)
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }
}

// MARK: - Menu Bar View

@MainActor
struct MenuBarView: View {

    // MARK: - Dependencies

    @ObservedObject var bluetooth: BluetoothManager

    @ObservedObject var deviceStore: DeviceStore

    @ObservedObject var scheduler: MeasurementScheduler
    var openSettings: () -> Void
    var openAbout: () -> Void

    @AppStorage("loruv.climate.useFahrenheit")
    private var useFahrenheit = false

    private var reading: ClimateReading? {

        guard let id = deviceStore.selectedDeviceID else {
            return nil
        }

        return bluetooth.reading(for: id)
    }

    // MARK: - Main View

    var body: some View {

        VStack(alignment: .leading, spacing: 16) {

            header

            Divider()

            if deviceStore.selectedDevice != nil {

                measurementCards

                batterySection

                Divider()

                statusSection

                timingSection

                refreshButton

            } else {

                noDeviceView
            }

            Divider()

            footer
        }
        .padding(18)
        .frame(width: 340)
    }

    // MARK: - Header

    private var header: some View {

        HStack(spacing: 12) {

            VStack(alignment: .leading, spacing: 4) {

                Text("Loruv Climate")
                    .font(.title2.bold())

                if let device = deviceStore.selectedDevice {

                    Text(verbatim: device.name)
                        .font(.callout.weight(.medium))

                    Text(verbatim: device.model)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                } else {

                    Text(L("No device selected"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button(action: openSettings) {

                Image(systemName: "gearshape")
                    .font(.system(size: 20))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .help(L("Settings"))
            .accessibilityLabel(L("Settings"))
        }
    }

    // MARK: - Measurement Cards

    private var measurementCards: some View {

        HStack(spacing: 12) {

            measurementCard(
                title: L("Temperature"),
                value: reading.map {
                    temperatureText(
                        $0.temperature,
                        fahrenheit: useFahrenheit
                    )
                } ?? "—",
                symbol: "thermometer.medium",
                color: .orange
            )

            measurementCard(
                title: L("Humidity"),
                value: reading.map {
                    (Double($0.humidity) / 100)
                        .formatted(.percent)
                } ?? "—",
                symbol: "humidity.fill",
                color: .blue
            )
        }
    }

    private func measurementCard(
        title: String,
        value: String,
        symbol: String,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 10) {

            Image(systemName: symbol)
                .font(.system(size: 25))
                .foregroundStyle(color)

            Text(verbatim: value)
                .font(.system(
                    size: 28,
                    weight: .semibold,
                    design: .rounded
                ))
                .monospacedDigit()
                .contentTransition(.numericText())
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text(verbatim: title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            .quaternary.opacity(0.5),
            in: RoundedRectangle(
                cornerRadius: 18,
                style: .continuous
            )
        )
    }

    // MARK: - Battery

    private var batteryColor: Color {

        guard let percentage =
                reading?.batteryPercentage else {
            return .secondary
        }

        switch percentage {

        case 0...15:
            return .red

        case 16...30:
            return .orange

        default:
            return .green
        }
    }

    private var batterySymbol: String {

        guard let percentage =
                reading?.batteryPercentage else {
            return "battery.0percent"
        }

        switch percentage {

        case 0...10:
            return "battery.0percent"

        case 11...35:
            return "battery.25percent"

        case 36...60:
            return "battery.50percent"

        case 61...85:
            return "battery.75percent"

        default:
            return "battery.100percent"
        }
    }

    private var batterySection: some View {

        VStack(spacing: 8) {

            HStack(spacing: 8) {

                Image(systemName: batterySymbol)
                    .font(.system(size: 20))
                    .foregroundStyle(batteryColor)

                Text(L("Estimated battery level"))
                    .font(.callout)

                Spacer()

                if let reading {

                    Text(
                        (Double(reading.batteryPercentage) / 100)
                            .formatted(.percent)
                    )
                    .font(.callout.weight(.semibold))
                    .monospacedDigit()

                } else {

                    Text("—")
                        .foregroundStyle(.secondary)
                }
            }

            if let reading {

                ProgressView(
                    value: Double(reading.batteryPercentage),
                    total: 100
                )
                .progressViewStyle(.linear)
                .tint(batteryColor)
            }
        }
        .help(
            L("Battery level is estimated from the measured voltage.")
        )
    }

    // MARK: - Live Status

    private var statusSection: some View {

        HStack(spacing: 10) {

            if bluetooth.isBusy {

                ProgressView()
                    .controlSize(.small)

            } else {

                Image(systemName: "antenna.radiowaves.left.and.right")
                    .foregroundStyle(.secondary)
            }

            Text(verbatim: bluetooth.status)
                .font(.callout)
                .foregroundStyle(
                    bluetooth.isBusy
                    ? Color.primary
                    : Color.secondary
                )
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )

            Spacer()
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(
            .quaternary.opacity(0.5),
            in: RoundedRectangle(
                cornerRadius: 10
            )
        )
        .animation(
            .easeInOut(duration: 0.2),
            value: bluetooth.isBusy
        )
    }

    // MARK: - Measurement Times

    private var timingSection: some View {

        VStack(spacing: 9) {

            HStack {

                Text(L("Last reading"))

                Spacer()

                if let timestamp = reading?.timestamp {

                    Text(
                        timestamp,
                        format: .dateTime
                            .day()
                            .month()
                            .hour()
                            .minute()
                    )
                    .foregroundStyle(.primary)

                } else {

                    Text("—")
                }
            }

            HStack {

                Text(L("Next reading"))

                Spacer()

                if !scheduler.automaticEnabled {

                    Text(L("Manual only"))
                        .foregroundStyle(.primary)

                } else if let next = scheduler.nextReading {

                    Text(
                        next,
                        format: .dateTime
                            .day()
                            .month()
                            .hour()
                            .minute()
                    )
                    .foregroundStyle(.primary)

                } else {

                    Text("—")
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .monospacedDigit()
    }

    // MARK: - Refresh Button

    private var refreshButtonContent: some View {

        Button {

            scheduler.refreshNow()

        } label: {

            HStack(spacing: 8) {

                if bluetooth.isBusy {

                    ProgressView()
                        .controlSize(.small)

                    Text(L("Please wait…"))

                } else {

                    Image(systemName: "arrow.clockwise")

                    Text(L("Refresh now"))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
        }
        .controlSize(.large)
        .disabled(
            bluetooth.isBusy ||
            deviceStore.selectedDevice == nil
        )
    }

    @ViewBuilder
    private var refreshButton: some View {

        if #available(macOS 26.0, *) {

            refreshButtonContent
                .buttonStyle(.glassProminent)

        } else {

            refreshButtonContent
                .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - No Device

    private var noDeviceView: some View {

        VStack(spacing: 14) {

            Image(systemName: "thermometer.medium")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)

            Text(L("No device selected"))
                .font(.headline)

            Text(
                L("Add a sensor in Settings to start monitoring your environment.")
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            Button(action: openSettings) {

                Label(
                    L("Open Settings"),
                    systemImage: "gearshape"
                )
                .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    // MARK: - Footer

    private var footer: some View {

        HStack {

            Button(action: openSettings) {

                Label(
                    L("Settings"),
                    systemImage: "gearshape"
                )
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: openAbout) {
                Label(
                    L("Info"),
                    systemImage: "info.circle"
                )
            }
            .buttonStyle(.plain)
            .help(L("About Loruv Climate"))

            Spacer()

            Button {

                scheduler.stop()
                bluetooth.cancel()

                NSApplication.shared.terminate(nil)

            } label: {

                Label(
                    L("Quit"),
                    systemImage: "power"
                )
            }
            .buttonStyle(.plain)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}

