//
//  RamadanCalendarView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import IbadDesign
import MiqatKit
import SwiftUI

/// A single month calendar showing only Ramadan, styled after the system calendar. There's no
/// month header or paging, so no other month can be reached. A checkmark marks a fasted day,
/// a filled circle a missed one, and days after today are dimmed and can't be tapped.
struct RamadanCalendarView: View {
    let ramadan: MiqatRamadan
    let status: (Int) -> FastingLogFeature.State.DayStatus
    let onTapDay: (Int) -> Void

    @Environment(\.locale) private var locale

    private static let ramadanMonth = 9
    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.locale = locale
        return calendar
    }

    /// Weekday symbols starting from the locale's first day of the week.
    private var weekdaySymbols: [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    /// Empty cells before the first of Ramadan so it lands under its weekday.
    private var leadingBlanks: Int {
        let firstOfRamadan = DateComponents(year: ramadan.hijriYear, month: Self.ramadanMonth, day: 1)
        guard let date = calendar.date(from: firstOfRamadan) else { return 0 }
        return (calendar.component(.weekday, from: date) - calendar.firstWeekday + 7) % 7
    }

    /// Every grid cell in order. One list with distinct ids, because sibling `ForEach`s in a
    /// lazy grid that reuse the same ids (weekday 1, blank 1, day 1) collapse into one cell.
    private var cells: [Cell] {
        weekdaySymbols.enumerated().map { Cell.weekday(index: $0.offset, symbol: $0.element) }
            + (0..<leadingBlanks).map(Cell.blank)
            + (1...ramadan.dayCount).map(Cell.day)
    }

    var body: some View {
        LazyVGrid(columns: Self.columns, spacing: Spacing.standard.rawValue) {
            ForEach(cells) { cell in
                switch cell {
                case let .weekday(_, symbol):
                    Text(symbol)
                        .font(.text(.caption, weight: .semibold))
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                case .blank:
                    Color.clear.frame(height: 1)

                case let .day(day):
                    let dayStatus = status(day)
                    Button {
                        onTapDay(day)
                    } label: {
                        DayCell(day: day, status: dayStatus, isToday: day == ramadan.currentDay)
                    }
                    .buttonStyle(.plain)
                    .disabled(dayStatus == .upcoming)
                }
            }
        }
    }
}

private enum Cell: Identifiable {
    case weekday(index: Int, symbol: String)
    case blank(Int)
    case day(Int)

    var id: String {
        switch self {
        case let .weekday(index, _): "weekday-\(index)"
        case let .blank(index): "blank-\(index)"
        case let .day(day): "day-\(day)"
        }
    }
}

private struct DayCell: View {
    let day: Int
    let status: FastingLogFeature.State.DayStatus
    let isToday: Bool

    private static let circleSize: CGFloat = 40

    var body: some View {
        VStack(spacing: Spacing.extraExtraSmall.rawValue) {
            Text(day, format: .number)
                .font(.system(.title3, design: .rounded).weight(isToday ? .semibold : .regular))
                .foregroundStyle(foreground)
                .frame(width: Self.circleSize, height: Self.circleSize)
                .background {
                    if status == .missed {
                        Circle().fill(Color.orange)
                    }
                }

            // Always laid out, so every row keeps the same height.
            Image(systemName: "checkmark")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Color.accentColor)
                .opacity(status == .fasted ? 1 : 0)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .animation(.snappy, value: status)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("fasting_day_accessibility \(day)"))
        .accessibilityValue(accessibilityStatus)
        .accessibilityHint("fasting_day_hint")
    }

    private var foreground: Color {
        switch status {
        case .missed: .white
        case .upcoming: Color(.tertiaryLabel)
        case .fasted: isToday ? .accentColor : .primary
        }
    }

    private var accessibilityStatus: Text {
        switch status {
        case .fasted: Text("fasting_fasted")
        case .missed: Text("fasting_missed")
        case .upcoming: Text("fasting_upcoming")
        }
    }
}
