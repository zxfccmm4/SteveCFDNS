//
//  Item.swift
//  SteveCFDNS
//
//  Created by Steve Zhou on 2026/2/11.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
