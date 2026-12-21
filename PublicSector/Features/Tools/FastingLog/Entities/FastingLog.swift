//
//  FastingLog.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

/// The user's Ramadan fasting record. Every Ramadan day that has passed counts as fasted
/// unless it is listed in `missedDays`.
struct FastingLog: Codable, Equatable {
    /// Ramadan days the user didn't fast, keyed by Hijri year.
    var missedDays: [Int: Set<Int>] = [:]

    var totalMissedCount: Int {
        missedDays.values.reduce(0) { $0 + $1.count }
    }

    func missedDays(inYear hijriYear: Int) -> Set<Int> {
        missedDays[hijriYear] ?? []
    }

    mutating func toggleMissed(day: Int, inYear hijriYear: Int) {
        var days = missedDays(inYear: hijriYear)
        if days.remove(day) == nil {
            days.insert(day)
        }
        missedDays[hijriYear] = days.isEmpty ? nil : days
    }
}
