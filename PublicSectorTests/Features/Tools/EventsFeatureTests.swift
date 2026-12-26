//
//  EventsFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 21/12/2026.
//

import MiqatKit
import Testing

@Suite
struct EventsFeatureTests {
    /// 2030 starts two Ramadans (1451 on 5 January, 1452 on 26 December). The events list is keyed
    /// by occurrence id, so both must get their own row instead of SwiftUI reusing the first.
    @Test
    func aYearWithTwoRamadansGivesEachOccurrenceItsOwnID() {
        let events = MiqatService.liveValue.getIslamicEvents(2030)

        #expect(events.filter { $0.event == .firstOfRamadan }.count == 2)
        #expect(Set(events.map(\.id)).count == events.count)
    }
}
