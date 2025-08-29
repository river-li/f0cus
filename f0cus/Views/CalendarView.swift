//
//  CalendarView.swift
//  f0cus
//
//  Calendar view for scheduling focus sessions
//

import SwiftUI
import SwiftData

struct CalendarView: View {
    @Query(sort: \FocusEvent.startDate) private var events: [FocusEvent]
    @Environment(\.modelContext) private var modelContext
    @State private var selectedDate = Date()
    @State private var showingEventDetail = false
    @State private var selectedEvent: FocusEvent?
    @State private var showingNewEvent = false
    @State private var newEventStartDate: Date?
    @State private var newEventEndDate: Date?
    @State private var viewMode: CalendarViewMode = .week
    
    enum CalendarViewMode: String, CaseIterable {
        case day = "Day"
        case week = "Week"
        case month = "Month"
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // View mode selector
                Picker("View Mode", selection: $viewMode) {
                    ForEach(CalendarViewMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                
                // Calendar content based on view mode
                switch viewMode {
                case .day:
                    ThreeDayCalendarView(
                        selectedDate: $selectedDate,
                        events: eventsForThreeDays(around: selectedDate),
                        onEventTap: { event in
                            selectedEvent = event
                            showingEventDetail = true
                        }
                    )
                case .week:
                    WeekCalendarView(
                        selectedDate: $selectedDate,
                        events: eventsForWeek(containing: selectedDate),
                        onEventTap: { event in
                            selectedEvent = event
                            showingEventDetail = true
                        }
                    )
                case .month:
                    MonthCalendarView(
                        selectedDate: $selectedDate,
                        events: events,
                        onEventTap: { event in
                            selectedEvent = event
                            showingEventDetail = true
                        },
                        onDateSelect: { date in
                            selectedDate = date
                            viewMode = .day  // Navigate to day view when clicking a date
                        }
                    )
                }
                
                Spacer()
            }
            .navigationTitle("Focus Calendar")
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    HStack {
                        Button(action: previousPeriod) {
                            Image(systemName: "chevron.left")
                        }
                        
                        Button(action: { selectedDate = Date() }) {
                            Text("Today")
                        }
                        
                        Button(action: nextPeriod) {
                            Image(systemName: "chevron.right")
                        }
                    }
                }
                
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showingNewEvent = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingEventDetail) {
                if let event = selectedEvent {
                    EventDetailView(event: event)
                }
            }
            .sheet(isPresented: $showingNewEvent) {
                EventDetailView(
                    event: nil,
                    suggestedDate: newEventStartDate ?? selectedDate,
                    suggestedEndDate: newEventEndDate
                )
            }
            .calendarDragSelection(
                onEventCreated: { _ in
                    // Refresh view if needed
                },
                onExpandToFullEditor: { start, end in
                    newEventStartDate = start
                    newEventEndDate = end
                    showingNewEvent = true
                }
            )
        }
    }
    
    private func filteredEvents(for date: Date) -> [FocusEvent] {
        let calendar = Calendar.current
        return events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
    }
    
    private func eventsForWeek(containing date: Date) -> [FocusEvent] {
        let calendar = Calendar.current
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: date) else {
            return []
        }
        
        return events.filter { event in
            event.startDate >= weekInterval.start && event.startDate < weekInterval.end
        }
    }
    
    private func eventsForThreeDays(around date: Date) -> [FocusEvent] {
        let calendar = Calendar.current
        guard let startDate = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: date)),
              let endDate = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: date)) else {
            return []
        }
        
        return events.filter { event in
            event.startDate >= startDate && event.startDate < endDate
        }
    }
    
    private func previousPeriod() {
        let calendar = Calendar.current
        switch viewMode {
        case .day:
            selectedDate = calendar.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
        case .week:
            selectedDate = calendar.date(byAdding: .weekOfYear, value: -1, to: selectedDate) ?? selectedDate
        case .month:
            selectedDate = calendar.date(byAdding: .month, value: -1, to: selectedDate) ?? selectedDate
        }
    }
    
    private func nextPeriod() {
        let calendar = Calendar.current
        switch viewMode {
        case .day:
            selectedDate = calendar.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
        case .week:
            selectedDate = calendar.date(byAdding: .weekOfYear, value: 1, to: selectedDate) ?? selectedDate
        case .month:
            selectedDate = calendar.date(byAdding: .month, value: 1, to: selectedDate) ?? selectedDate
        }
    }
}

// MARK: - Three Day View

struct ThreeDayCalendarView: View {
    @Binding var selectedDate: Date
    let events: [FocusEvent]
    let onEventTap: (FocusEvent) -> Void
    
    @EnvironmentObject private var selectionState: CalendarDragSelectionState
    
    private let hourHeight: CGFloat = 60
    private let timeSlotMinutes = 30
    
    var threeDays: [Date] {
        let calendar = Calendar.current
        return (-1...1).compactMap {
            calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: selectedDate))
        }
    }
    
    var body: some View {
        GeometryReader { geometry in
            let dayWidth = (geometry.size.width - 60) / 3
            
            VStack(spacing: 0) {
                // Date headers
                HStack(spacing: 0) {
                    Text("")
                        .frame(width: 60)
                    
                    ForEach(Array(threeDays.enumerated()), id: \.offset) { index, day in
                        VStack(spacing: 4) {
                            Text(dayName(day))
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(Calendar.current.component(.day, from: day))")
                                .font(.headline)
                                .foregroundColor(Calendar.current.isDateInToday(day) ? .white : .primary)
                                .padding(6)
                                .background(
                                    Circle()
                                        .fill(Calendar.current.isDateInToday(day) ? Color.accentColor : Color.clear)
                                        .frame(width: 32, height: 32)
                                )
                        }
                        .frame(width: dayWidth)
                    }
                }
                .padding(.vertical, 8)
                .background(Color(NSColor.controlBackgroundColor))
                
                ScrollView {
                    ZStack(alignment: .topLeading) {
                        // Time grid background
                        VStack(spacing: 0) {
                            ForEach(0..<48) { slotIndex in
                                let hour = slotIndex / 2
                                let isHourMark = slotIndex % 2 == 0
                                
                                HStack(spacing: 0) {
                                    // Time label
                                    if isHourMark {
                                        Text(formatHour(hour))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .frame(width: 55, alignment: .trailing)
                                    } else {
                                        Text("")
                                            .frame(width: 55)
                                    }
                                    
                                    // Day columns
                                    ForEach(Array(threeDays.enumerated()), id: \.offset) { dayIndex, day in
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.05))
                                            .frame(width: dayWidth, height: hourHeight / 2)
                                            .overlay(
                                                Rectangle()
                                                    .stroke(Color.gray.opacity(isHourMark ? 0.2 : 0.1), lineWidth: 0.5)
                                            )
                                    }
                                }
                            }
                        }
                        
                        // TimeSlotBackground for visual feedback during drag
                        ForEach(Array(threeDays.enumerated()), id: \.offset) { dayIndex, day in
                            ForEach(0..<48) { slotIndex in
                                TimeSlotBackground(
                                    slotDate: timeForSlot(slotIndex, on: day) ?? day,
                                    timeSlotMinutes: timeSlotMinutes
                                )
                                .frame(width: dayWidth, height: hourHeight / 2)
                                .offset(x: 60 + CGFloat(dayIndex) * dayWidth, y: CGFloat(slotIndex) * hourHeight / 2)
                                .allowsHitTesting(false)
                            }
                        }
                        
                        // Selection overlay for each day
                        ForEach(Array(threeDays.enumerated()), id: \.offset) { dayIndex, day in
                            CalendarSelectionOverlay(
                                slotHeight: hourHeight / 2,
                                slotWidth: dayWidth,
                                timeSlotMinutes: timeSlotMinutes,
                                startOfDay: day,
                                xOffset: 60 + CGFloat(dayIndex) * dayWidth
                            )
                        }
                        
                        // Events overlay
                        ForEach(events) { event in
                            if let dayIndex = dayIndexForEvent(event) {
                                ThreeDayEventBlock(
                                    event: event,
                                    dayIndex: dayIndex,
                                    dayWidth: dayWidth,
                                    hourHeight: hourHeight,
                                    onTap: { onEventTap(event) }
                                )
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .modifier(CalendarDragGesture(
                        slotHeight: hourHeight / 2,
                        slotWidth: dayWidth,
                        timeSlotMinutes: timeSlotMinutes,
                        startOfDay: threeDays[0], // Use first day as reference
                        dayOffset: 0, // Start from first day
                        xOffset: 60, // Account for time labels
                        dayCount: 3 // Three days
                    ))
                }
            }
        }
    }
    
    private func slotBackground(dayIndex: Int, slotIndex: Int) -> Color {
        return Color.gray.opacity(0.05)
    }
    
    
    private func timeForSlot(_ slot: Int, on date: Date) -> Date? {
        let calendar = Calendar.current
        let hour = slot / 2
        let minute = (slot % 2) * 30
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date)
    }
    
    private func dayIndexForEvent(_ event: FocusEvent) -> Int? {
        threeDays.firstIndex { day in
            Calendar.current.isDate(event.startDate, inSameDayAs: day)
        }
    }
    
    private func dayName(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date).lowercased()
    }
    
    private func formatTimeRange(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let startStr = formatter.string(from: start)
        let endStr = formatter.string(from: end)
        return "\(startStr) - \(endStr)"
    }
}

struct ThreeDayEventBlock: View {
    let event: FocusEvent
    let dayIndex: Int
    let dayWidth: CGFloat
    let hourHeight: CGFloat
    let onTap: () -> Void
    
    private var offset: CGSize {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: event.startDate)
        let minute = calendar.component(.minute, from: event.startDate)
        
        return CGSize(
            width: 60 + CGFloat(dayIndex) * dayWidth + 2,
            height: CGFloat(hour) * hourHeight + CGFloat(minute) / 60 * hourHeight
        )
    }
    
    private var height: CGFloat {
        let duration = event.endDate.timeIntervalSince(event.startDate)
        return max(20, CGFloat(duration / 3600) * hourHeight)
    }
    
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color(hex: event.color).opacity(0.8))
            .frame(width: dayWidth - 4, height: height)
            .overlay(
                VStack(alignment: .leading) {
                    Text(event.title)
                        .font(.caption)
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(timeString)
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.8))
                }
                .padding(4)
                , alignment: .topLeading
            )
            .offset(offset)
            .onTapGesture(perform: onTap)
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: event.startDate)
    }
}

// MARK: - Day View

struct DayCalendarView: View {
    @Binding var selectedDate: Date
    let events: [FocusEvent]
    let onEventTap: (FocusEvent) -> Void
    let onEmptySlotTap: (Date) -> Void
    
    private let hourHeight: CGFloat = 60
    
    var body: some View {
        ScrollView {
            ZStack(alignment: .topLeading) {
                // Hour grid
                VStack(spacing: 0) {
                    ForEach(0..<24) { hour in
                        HStack {
                            Text(formatHour(hour))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 50, alignment: .trailing)
                            
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 1)
                            
                            Spacer()
                        }
                        .frame(height: hourHeight)
                        .onTapGesture {
                            let calendar = Calendar.current
                            if let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: selectedDate) {
                                onEmptySlotTap(date)
                            }
                        }
                    }
                }
                
                // Events overlay
                ForEach(events) { event in
                    EventBlock(
                        event: event,
                        hourHeight: hourHeight,
                        onTap: { onEventTap(event) }
                    )
                }
            }
            .padding(.horizontal)
        }
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date).lowercased()
    }
}

// MARK: - Week View

struct WeekCalendarView: View {
    @Binding var selectedDate: Date
    let events: [FocusEvent]
    let onEventTap: (FocusEvent) -> Void
    
    @EnvironmentObject private var selectionState: CalendarDragSelectionState
    
    private let hourHeight: CGFloat = 40
    
    var weekDays: [Date] {
        let calendar = Calendar.current
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: selectedDate)?.start ?? selectedDate
        return (0..<7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: startOfWeek)
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Day headers
            HStack(spacing: 0) {
                Text("")
                    .frame(width: 50)
                
                ForEach(weekDays, id: \.self) { day in
                    VStack {
                        Text(dayName(day))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(Calendar.current.component(.day, from: day))")
                            .font(.headline)
                            .foregroundColor(Calendar.current.isDateInToday(day) ? .white : .primary)
                            .padding(4)
                            .background(
                                Circle()
                                    .fill(Calendar.current.isDateInToday(day) ? Color.accentColor : Color.clear)
                                    .frame(width: 28, height: 28)
                            )
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 8)
            
            GeometryReader { geometry in
                let dayWidth = (geometry.size.width - 50) / 7
                
                ScrollView {
                    ZStack(alignment: .topLeading) {
                        // Hour grid background
                        VStack(spacing: 0) {
                            ForEach(0..<24) { hour in
                                HStack(spacing: 0) {
                                    Text(formatHour(hour))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .frame(width: 50, alignment: .trailing)
                                    
                                    ForEach(Array(weekDays.enumerated()), id: \.offset) { dayIndex, day in
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.05))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: hourHeight)
                                            .border(Color.gray.opacity(0.2), width: 0.5)
                                    }
                                }
                            }
                        }
                        
                        // TimeSlotBackground for visual feedback during drag
                        ForEach(Array(weekDays.enumerated()), id: \.offset) { dayIndex, day in
                            ForEach(0..<24) { hour in
                                TimeSlotBackground(
                                    slotDate: Calendar.current.date(
                                        bySettingHour: hour,
                                        minute: 0,
                                        second: 0,
                                        of: day
                                    ) ?? day,
                                    timeSlotMinutes: 60
                                )
                                .frame(width: dayWidth, height: hourHeight)
                                .offset(x: 50 + CGFloat(dayIndex) * dayWidth, y: CGFloat(hour) * hourHeight)
                                .allowsHitTesting(false)
                            }
                        }
                        
                        // Selection overlay for each day
                        ForEach(Array(weekDays.enumerated()), id: \.offset) { dayIndex, day in
                            CalendarSelectionOverlay(
                                slotHeight: hourHeight,
                                slotWidth: dayWidth,
                                timeSlotMinutes: 60,
                                startOfDay: day,
                                xOffset: 50 + CGFloat(dayIndex) * dayWidth
                            )
                        }
                        
                        // Events overlay
                        ForEach(events) { event in
                            WeekEventBlock(
                                event: event,
                                weekDays: weekDays,
                                hourHeight: hourHeight,
                                onTap: { onEventTap(event) }
                            )
                        }
                        
                        // Invisible overlay for drag gesture
                        Color.clear
                            .contentShape(Rectangle())
                            .frame(width: geometry.size.width, height: CGFloat(24 * hourHeight))
                            .modifier(CalendarDragGesture(
                                slotHeight: hourHeight,
                                slotWidth: dayWidth,
                                timeSlotMinutes: 60, // Week view uses hour slots
                                startOfDay: weekDays.first ?? selectedDate,
                                dayOffset: 0,
                                xOffset: 50,
                                dayCount: 7
                            ))
                    }
                    .frame(height: CGFloat(24 * hourHeight))
                }
            }
        }
    }
    
    private func slotBackground(dayIndex: Int, hour: Int) -> Color {
        return Color.gray.opacity(0.05)
    }
    
    private func dayName(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date).lowercased()
    }
    
    private func formatTimeRange(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let startStr = formatter.string(from: start)
        let endStr = formatter.string(from: end)
        return "\(startStr) - \(endStr)"
    }
}

// MARK: - Month View

struct MonthCalendarView: View {
    @Binding var selectedDate: Date
    let events: [FocusEvent]
    let onEventTap: (FocusEvent) -> Void
    let onDateSelect: (Date) -> Void
    
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    
    var monthDays: [Date?] {
        let calendar = Calendar.current
        let startOfMonth = calendar.dateInterval(of: .month, for: selectedDate)?.start ?? selectedDate
        let range = calendar.range(of: .day, in: .month, for: startOfMonth)!
        let numberOfDays = range.count
        
        let firstWeekday = calendar.component(.weekday, from: startOfMonth) - 1
        let totalCells = ((numberOfDays + firstWeekday) / 7 + 1) * 7
        
        var days: [Date?] = Array(repeating: nil, count: firstWeekday)
        
        for day in 0..<numberOfDays {
            if let date = calendar.date(byAdding: .day, value: day, to: startOfMonth) {
                days.append(date)
            }
        }
        
        while days.count < totalCells {
            days.append(nil)
        }
        
        return days
    }
    
    var body: some View {
        VStack {
            // Month/Year header
            Text(monthYearString)
                .font(.title)
                .padding()
            
            // Weekday headers
            HStack {
                ForEach(["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], id: \.self) { day in
                    Text(day)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)
            
            // Calendar grid
            LazyVGrid(columns: columns, spacing: 1) {
                ForEach(Array(monthDays.enumerated()), id: \.offset) { _, date in
                    if let date = date {
                        DayCell(
                            date: date,
                            events: eventsForDate(date),
                            isSelected: Calendar.current.isDate(date, inSameDayAs: selectedDate),
                            onTap: { onDateSelect(date) }
                        )
                    } else {
                        Color.clear
                            .frame(height: 60)
                    }
                }
            }
            .padding()
        }
    }
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedDate)
    }
    
    private func eventsForDate(_ date: Date) -> [FocusEvent] {
        let calendar = Calendar.current
        return events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
    }
}

// MARK: - Event Components

struct EventBlock: View {
    let event: FocusEvent
    let hourHeight: CGFloat
    let onTap: () -> Void
    
    private var offset: CGFloat {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: event.startDate)
        let minute = calendar.component(.minute, from: event.startDate)
        return CGFloat(hour) * hourHeight + CGFloat(minute) / 60 * hourHeight
    }
    
    private var height: CGFloat {
        let duration = event.endDate.timeIntervalSince(event.startDate)
        return CGFloat(duration / 3600) * hourHeight
    }
    
    var body: some View {
        HStack {
            Spacer()
                .frame(width: 55)
            
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: event.color).opacity(0.8))
                .overlay(
                    VStack(alignment: .leading) {
                        Text(event.title)
                            .font(.caption)
                            .foregroundColor(.white)
                        Text(timeString)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(4)
                    , alignment: .topLeading
                )
                .offset(y: offset)
                .frame(height: max(20, height))
                .onTapGesture(perform: onTap)
            
            Spacer()
                .frame(width: 10)
        }
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let start = formatter.string(from: event.startDate)
        let end = formatter.string(from: event.endDate)
        return "\(start) - \(end)"
    }
}

struct WeekEventBlock: View {
    let event: FocusEvent
    let weekDays: [Date]
    let hourHeight: CGFloat
    let onTap: () -> Void
    
    private var dayIndex: Int? {
        weekDays.firstIndex { day in
            Calendar.current.isDate(event.startDate, inSameDayAs: day)
        }
    }
    
    private var offset: CGSize {
        guard let dayIndex = dayIndex else { return .zero }
        
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: event.startDate)
        let minute = calendar.component(.minute, from: event.startDate)
        
        let screenWidth = NSScreen.main?.frame.width ?? 800
        let dayWidth = (screenWidth - 50) / 7
        
        return CGSize(
            width: 55 + CGFloat(dayIndex) * dayWidth,
            height: CGFloat(hour) * hourHeight + CGFloat(minute) / 60 * hourHeight
        )
    }
    
    private var height: CGFloat {
        let duration = event.endDate.timeIntervalSince(event.startDate)
        return CGFloat(duration / 3600) * hourHeight
    }
    
    var body: some View {
        if dayIndex != nil {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: event.color).opacity(0.8))
                .frame(width: (NSScreen.main?.frame.width ?? 800 - 50) / 7 - 5, height: max(15, height))
                .overlay(
                    Text(event.title)
                        .font(.caption2)
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(2)
                )
                .offset(offset)
                .onTapGesture(perform: onTap)
        }
    }
}

struct DayCell: View {
    let date: Date
    let events: [FocusEvent]
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        VStack {
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.headline)
                .foregroundColor(isToday ? .accentColor : .primary)
            
            if !events.isEmpty {
                HStack(spacing: 2) {
                    ForEach(events.prefix(3)) { event in
                        Circle()
                            .fill(Color(hex: event.color))
                            .frame(width: 4, height: 4)
                    }
                    if events.count > 3 {
                        Text("+\(events.count - 3)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
        }
        .frame(height: 60)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isToday ? Color.accentColor : Color.clear, lineWidth: 2)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
    
    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
}