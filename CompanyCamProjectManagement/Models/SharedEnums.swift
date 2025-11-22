//
//  SharedEnums.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/19/25.
//

import Foundation

enum SyncStatus: String, Codable {
    case pending = "pending"
    case syncing = "syncing"
    case synced = "synced"
    case failed = "failed"
}
