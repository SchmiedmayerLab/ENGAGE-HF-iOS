//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import FHIRModelsExtensions
import Foundation
import HealthKit
import ModelsR4


extension HKSample {
    private static func stringExtensions(_ fields: [(String, String?)], under url: FHIRExtensionURL) -> [ModelsR4.Extension] {
        fields.compactMap { key, value in
            value.map { .init(url: url.appending(component: key), value: .string($0.asFHIRStringPrimitive())) }
        }
    }

    /// Preserves the source, device, and string metadata supplied by the study's measurement paths.
    func vitalObservationExtensions() throws -> [ModelsR4.Extension] {
        let base = try FHIRExtensionURL("https://bdh.stanford.edu/fhir/defs")
        var result: [ModelsR4.Extension] = []
        if let device {
            let url = base.appending(component: "sourceDevice")
            let fields = [
                ("name", device.name), ("manufacturer", device.manufacturer), ("model", device.model),
                ("hardwareVersion", device.hardwareVersion), ("firmwareVersion", device.firmwareVersion),
                ("softwareVersion", device.softwareVersion), ("localIdentifier", device.localIdentifier),
                (#keyPath(HKDevice.udiDeviceIdentifier), device.udiDeviceIdentifier)
            ]
            result.append(.init(extension: Self.stringExtensions(fields, under: url), url: url))
        }
        // HealthKit has no source revision for a measurement that has never been saved to its store.
        if let revision = sourceRevision as HKSourceRevision?, !revision.source.name.isEmpty || !revision.source.bundleIdentifier.isEmpty {
            let url = base.appending(component: "sourceRevision")
            let source = url.appending(component: "source")
            let sourceFields = Self.stringExtensions([
                ("name", revision.source.name), ("bundleIdentifier", revision.source.bundleIdentifier)
            ], under: source)
            let version = revision.operatingSystemVersion
            let fields = Self.stringExtensions([
                ("version", revision.version), ("productType", revision.productType),
                ("OSVersion", "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)")
            ], under: url)
            result.append(.init(extension: [.init(extension: sourceFields, url: source)] + fields, url: url))
        }
        if let metadata {
            let url = base.appending(component: "metadata")
            let fields = metadata.keys.sorted().map { ($0, metadata[$0] as? String) }
            let entries = Self.stringExtensions(fields, under: url)
            if !entries.isEmpty {
                result.append(.init(extension: entries, url: url))
            }
        }
        return result
    }
}
