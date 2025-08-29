//
//  CalendarDragSelection.swift
//  f0cus
//
//  Reusable drag selection overlay for calendar views
//

import SwiftUI
import SwiftData

// MARK: - Drag Selection State

class CalendarDragSelectionState: ObservableObject {
    @Published var isDragging = false
    @Published var dragStart: Date?
    @Published var dragEnd: Date?
    @Published var showingQuickEventPopup = false
    
    func startDrag(at date: Date) {
        isDragging = true
        dragStart = date
        dragEnd = date
    }
    
    func updateDrag(to date: Date) {
        guard isDragging, let start = dragStart else { return }
        
        if date < start {
            dragStart = date
            dragEnd = start
        } else {
            dragEnd = date
        }
    }
    
    func endDrag() {
        if isDragging && dragStart != nil && dragEnd != nil {
            showingQuickEventPopup = true
        }
        isDragging = false
    }
    
    func reset() {
        isDragging = false
        dragStart = nil
        dragEnd = nil
        showingQuickEventPopup = false
    }
}

// MARK: - View Modifier

struct CalendarDragSelectionModifier: ViewModifier {
    @StateObject private var selectionState = CalendarDragSelectionState()
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [BlockedProfile]
    
    let onEventCreated: ((FocusEvent) -> Void)?
    let onExpandToFullEditor: ((Date, Date) -> Void)?
    
    func body(content: Content) -> some View {
        content
            .environmentObject(selectionState)
            .overlay(
                Group {
                    if selectionState.showingQuickEventPopup,
                       let start = selectionState.dragStart,
                       let end = selectionState.dragEnd {
                        
                        // Background overlay
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()
                            .onTapGesture {
                                selectionState.reset()
                            }
                        
                        // Quick event popup
                        QuickEventPopup(
                            isPresented: $selectionState.showingQuickEventPopup,
                            initialStartTime: start,
                            initialEndTime: end,
                            onSave: { startTime, endTime, profile in
                                saveQuickEvent(start: startTime, end: endTime, profile: profile)
                                selectionState.reset()
                            },
                            onExpand: {
                                let start = selectionState.dragStart ?? Date()
                                let end = selectionState.dragEnd ?? Date().addingTimeInterval(3600)
                                selectionState.reset()
                                onExpandToFullEditor?(start, end)
                            }
                        )
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: selectionState.showingQuickEventPopup)
            )
    }
    
    private func saveQuickEvent(start: Date, end: Date, profile: BlockedProfile?) {
        let event = FocusEvent(
            title: profile?.name ?? "Focus Session",
            startDate: start,
            endDate: end
        )
        
        event.color = profile?.colorHex ?? "#007AFF"
        event.isEnabled = true
        
        if let profile = profile {
            event.blockedApps = profile.blockedApps
            event.blockedWebsites = profile.blockedWebsites
            event.isWhitelistMode = profile.isAppWhitelistMode
            event.isWebsiteWhitelistMode = profile.isWebsiteWhitelistMode
        }
        
        modelContext.insert(event)
        
        do {
            try modelContext.save()
            onEventCreated?(event)
        } catch {
            print("Failed to save event: \(error)")
        }
    }
}

// MARK: - Extension for easy use

extension View {
    func calendarDragSelection(
        onEventCreated: ((FocusEvent) -> Void)? = nil,
        onExpandToFullEditor: ((Date, Date) -> Void)? = nil
    ) -> some View {
        modifier(CalendarDragSelectionModifier(
            onEventCreated: onEventCreated,
            onExpandToFullEditor: onExpandToFullEditor
        ))
    }
}

// MARK: - Drag Gesture Helper

struct CalendarDragGesture: ViewModifier {
    @EnvironmentObject private var selectionState: CalendarDragSelectionState
    
    let slotHeight: CGFloat
    let slotWidth: CGFloat
    let timeSlotMinutes: Int
    let startOfDay: Date
    let dayOffset: Int // For multi-day views
    let xOffset: CGFloat // X offset for time labels
    let dayCount: Int // Number of days in view
    
    func body(content: Content) -> some View {
        content
            .gesture(
                DragGesture(minimumDistance: 5)
                    .onChanged { value in
                        handleDragChanged(value)
                    }
                    .onEnded { _ in
                        selectionState.endDrag()
                    }
            )
    }
    
    private func handleDragChanged(_ value: DragGesture.Value) {
        // Calculate which day is being dragged on (for multi-day views)
        let adjustedX = value.location.x - xOffset
        
        // Only calculate day index if we're in bounds
        guard adjustedX >= 0 else { return }
        
        let dayIndex = Int(adjustedX / slotWidth)
        let clampedDayIndex = max(0, min(dayCount - 1, dayIndex))
        
        // Calculate the time slot
        let slotIndex = Int(value.location.y / slotHeight)
        guard slotIndex >= 0 else { return }
        
        let calendar = Calendar.current
        
        // Calculate the time based on slot
        let totalMinutes = slotIndex * timeSlotMinutes
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        
        // Calculate the actual date based on the day being dragged
        let actualDay = calendar.date(byAdding: .day, value: clampedDayIndex + dayOffset, to: startOfDay) ?? startOfDay
        
        var dateComponents = calendar.dateComponents([.year, .month, .day], from: actualDay)
        dateComponents.hour = hours
        dateComponents.minute = minutes
        
        guard let slotTime = calendar.date(from: dateComponents) else { return }
        
        if !selectionState.isDragging {
            selectionState.startDrag(at: slotTime)
        } else {
            selectionState.updateDrag(to: slotTime)
        }
    }
}

// MARK: - Selection Overlay Component

struct CalendarSelectionOverlay: View {
    @EnvironmentObject private var selectionState: CalendarDragSelectionState
    
    let slotHeight: CGFloat
    let slotWidth: CGFloat
    let timeSlotMinutes: Int
    let startOfDay: Date
    let xOffset: CGFloat
    
    var body: some View {
        if selectionState.isDragging,
           let start = selectionState.dragStart,
           let end = selectionState.dragEnd {
            
            let calendar = Calendar.current
            
            // Check if this overlay is for the correct day
            let startDayComponents = calendar.dateComponents([.year, .month, .day], from: startOfDay)
            let dragStartDayComponents = calendar.dateComponents([.year, .month, .day], from: start)
            let dragEndDayComponents = calendar.dateComponents([.year, .month, .day], from: end)
            
            // Only show overlay if the drag is on this day
            if startDayComponents == dragStartDayComponents && 
               startDayComponents == dragEndDayComponents {
                
                let startMinutes = calendar.dateComponents([.hour, .minute], from: start).hour! * 60 + 
                                   calendar.dateComponents([.hour, .minute], from: start).minute!
                let endMinutes = calendar.dateComponents([.hour, .minute], from: end).hour! * 60 + 
                                 calendar.dateComponents([.hour, .minute], from: end).minute!
                
                let minMinutes = min(startMinutes, endMinutes)
                let maxMinutes = max(startMinutes, endMinutes)
                
                let startSlot = minMinutes / timeSlotMinutes
                let endSlot = (maxMinutes / timeSlotMinutes) + 1
                
                let yOffset = CGFloat(startSlot) * slotHeight
                let height = CGFloat(endSlot - startSlot) * slotHeight
                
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
                                .fontWeight(.medium)
                                .foregroundColor(.white)
                            Text(formatTimeRange(min(start, end), max(start, end)))
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.9))
                        }
                        .padding(4)
                    )
                    .frame(width: slotWidth - 4, height: height)
                    .offset(x: xOffset + 2, y: yOffset)
            }
        }
    }
    
    private func formatTimeRange(_ start: Date, _ end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let startStr = formatter.string(from: start)
        let endStr = formatter.string(from: end)
        return "\(startStr) - \(endStr)"
    }
}

// MARK: - Time Slot Background Helper

struct TimeSlotBackground: View {
    @EnvironmentObject private var selectionState: CalendarDragSelectionState
    
    let slotDate: Date
    let timeSlotMinutes: Int
    
    var body: some View {
        Group {
            if selectionState.isDragging,
               let start = selectionState.dragStart,
               let end = selectionState.dragEnd {
                
                let minDate = min(start, end)
                let maxDate = max(start, end)
                
                // Round to nearest slot
                let calendar = Calendar.current
                let slotStart = roundToSlot(minDate, calendar: calendar)
                let slotEnd = roundToSlot(maxDate, calendar: calendar).addingTimeInterval(TimeInterval(timeSlotMinutes * 60))
                
                if slotDate >= slotStart && slotDate < slotEnd {
                    Color.accentColor.opacity(0.15)
                } else {
                    Color.clear
                }
            } else {
                Color.clear
            }
        }
    }
    
    private func roundToSlot(_ date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let minutes = components.minute ?? 0
        let roundedMinutes = (minutes / timeSlotMinutes) * timeSlotMinutes
        
        var newComponents = components
        newComponents.minute = roundedMinutes
        newComponents.second = 0
        newComponents.nanosecond = 0
        
        return calendar.date(from: newComponents) ?? date
    }
}