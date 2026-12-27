    // Encode common fields directly. The string value is the existing
    // Codable representation of PaceZone, including in older files.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(primaryUsedPercent, forKey: .primaryUsedPercent)
        try container.encode(paceZone.rawValue, forKey: .paceZone)
        if let observationFraction { try container.encode(observationFraction, forKey: .observationFraction) }
        if let seriesSource { try container.encode(seriesSource, forKey: .seriesSource) }
        if let seriesIdentity { try container.encode(seriesIdentity, forKey: .seriesIdentity) }
        if let recoveryOwner { try container.encode(recoveryOwner, forKey: .recoveryOwner) }
        if let windowUsage { try container.encode(windowUsage, forKey: .windowUsage) }
    }
