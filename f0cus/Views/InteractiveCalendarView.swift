//
//  InteractiveCalendarView.swift
//  f0cus
//
//  Interactive calendar with drag-to-select time slots
//

import SwiftUI
import SwiftData

struct InteractiveCalendarView: View {
    @Binding var selectedDate: Date
    @Binding var selectedStartTime: Date?
    @Binding var selectedEndTime: Date?
    let events: [FocusEvent]
    let onEventTap: (FocusEvent) -> Void
    let onTimeRangeSelected: (Date, Date) -> Void
    
    @State private var isDragging = false
    @State private var dragStartSlot: Int?
    @State private var dragCurrentSlot: Int?
    @State private var hoveredTime: Date?
    @State private var currentDragLocation: CGPoint = .zero
    
    private let hourHeight: CGFloat = 60
    private let timeSlotMinutes = 30 // 30-minute slots
    
    var body: some View {
        ScrollView {
            ZStack(alignment: .topLeading) {
                // Background grid with time slots
                VStack(spacing: 0) {
                    ForEach(0..<48) { slotIndex in // 48 half-hour slots in a day
                        let hour = slotIndex / 2
                        let isHourMark = slotIndex % 2 == 0
                        
                        HStack {
                            if isHourMark {
                                Text(formatHour(hour))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .frame(width: 50, alignment: .trailing)
                            } else {
                                Text("")
                                    .frame(width: 50)
                            }
                            
                            Rectangle()
                                .fill(Color.gray.opacity(isHourMark ? 0.2 : 0.1))
                                .frame(height: 1)
                            
                            Spacer()
                        }
                        .frame(height: hourHeight / 2)
                        .background(
                            slotBackground(for: slotIndex)
                        )
                        .onHover { isHovering in
                            if isHovering && !isDragging {
                                hoveredTime = timeForSlot(slotIndex)
                            }
                        }
                    }
                }
                .background(
                    GeometryReader { geometry in
                        Color.clear
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 5)
                                    .onChanged { value in
                                        handleGlobalDragChanged(value, geometry: geometry)
                                    }
                                    .onEnded { _ in
                                        handleDragEnded()
                                    }
                            )
                    }
                )
                
                // Selection overlay
                if isDragging || selectedStartTime != nil {
                    if let startSlot = isDragging ? dragStartSlot : slotForTime(selectedStartTime),
                       let endSlot = isDragging ? dragCurrentSlot : slotForTime(selectedEndTime) {
                        let minSlot = min(startSlot, endSlot)
                        let maxSlot = max(startSlot, endSlot)
                        
                        if let start = timeForSlot(minSlot),
                           let end = timeForSlot(maxSlot) {
                            SelectionOverlay(
                                startTime: start,
                                endTime: Calendar.current.date(byAdding: .minute, value: 30, to: end) ?? end,
                                hourHeight: hourHeight,
                                selectedDate: selectedDate
                            )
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
    
    private func slotBackground(for index: Int) -> some View {
        Group {
            // Highlight hovered slot
            if let hoveredTime = hoveredTime,
               let slotTime = timeForSlot(index),
               Calendar.current.isDate(slotTime, equalTo: hoveredTime, toGranularity: .minute) {
                Color.accentColor.opacity(0.1)
            }
            // Highlight selected range during drag
            else if isDragging,
                    let startSlot = dragStartSlot,
                    let currentSlot = dragCurrentSlot {
                let minSlot = min(startSlot, currentSlot)
                let maxSlot = max(startSlot, currentSlot)
                if index >= minSlot && index <= maxSlot {
                    Color.accentColor.opacity(0.15)
                } else {
                    Color.clear
                }
            } else {
                Color.clear
            }
        }
    }
    
    private func timeForSlot(_ index: Int) -> Date? {
        let calendar = Calendar.current
        let hour = index / 2
        let minute = (index % 2) * 30
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: selectedDate)
    }
    
    private func slotForTime(_ time: Date?) -> Int? {
        guard let time = time else { return nil }
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: time)
        let minute = calendar.component(.minute, from: time)
        return hour * 2 + (minute >= 30 ? 1 : 0)
    }
    
    private func slotForPosition(_ position: CGFloat) -> Int {
        let slotHeight = hourHeight / 2
        let slot = Int(position / slotHeight)
        return max(0, min(47, slot)) // Clamp to valid range
    }
    
    private func handleGlobalDragChanged(_ value: DragGesture.Value, geometry: GeometryProxy) {
        let adjustedY = value.location.y - 55 // Account for time label width
        let currentSlot = slotForPosition(adjustedY)
        
        if !isDragging {
            isDragging = true
            dragStartSlot = currentSlot
            dragCurrentSlot = currentSlot
        } else {
            dragCurrentSlot = currentSlot
        }
        
        currentDragLocation = value.location
    }
    
    private func handleDragEnded() {
        if let startSlot = dragStartSlot,
           let endSlot = dragCurrentSlot {
            let minSlot = min(startSlot, endSlot)
            let maxSlot = max(startSlot, endSlot)
            
            if let start = timeForSlot(minSlot),
               let end = timeForSlot(maxSlot) {
                let adjustedEnd = Calendar.current.date(byAdding: .minute, value: 30, to: end) ?? end
                selectedStartTime = start
                selectedEndTime = adjustedEnd
                onTimeRangeSelected(start, adjustedEnd)
            }
        }
        
        isDragging = false
        dragStartSlot = nil
        dragCurrentSlot = nil
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date).lowercased()
    }
}

// MARK: - Selection Overlay

struct SelectionOverlay: View {
    let startTime: Date
    let endTime: Date
    let hourHeight: CGFloat
    let selectedDate: Date
    
    private var offset: CGFloat {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: startTime)
        let minute = calendar.component(.minute, from: startTime)
        return CGFloat(hour) * hourHeight + CGFloat(minute) / 60 * hourHeight
    }
    
    private var height: CGFloat {
        let duration = endTime.timeIntervalSince(startTime)
        return CGFloat(duration / 3600) * hourHeight
    }
    
    var body: some View {
        HStack {
            Spacer()
                .frame(width: 55)
            
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.accentColor.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.accentColor, lineWidth: 2)
                )
                .overlay(
                    VStack {
                        Text("New Event")
                            .font(.caption)
                            .foregroundColor(.accentColor)
                        Text(timeRangeString)
                            .font(.caption2)
                            .foregroundColor(.accentColor.opacity(0.8))
                    }
                    .padding(4)
                )
                .offset(y: offset)
                .frame(height: max(20, height))
            
            Spacer()
                .frame(width: 10)
        }
    }
    
    private var timeRangeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let start = formatter.string(from: startTime)
        let end = formatter.string(from: endTime)
        return "\(start) - \(end)"
    }
}