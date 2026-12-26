import AppCore
import SwiftUI

/// The last seven days of load as bars, today on the right: training green, a match orange on top.
struct LoadDayBars: View {
    let days: [DayLoad]

    var body: some View {
        let top = max(days.map(\.total).max() ?? 0, 1)
        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(days, id: \.day) { day in
                    column(day, top: top)
                }
            }
            .frame(height: 64)
            HStack(spacing: 8) {
                ForEach(days, id: \.day) { day in
                    let isToday = Calendar.current.isDateInToday(day.day)
                    Text(day.day.formatted(.dateTime.weekday(.narrow)))
                        .font(.caption2.weight(isToday ? .bold : .regular))
                        .foregroundStyle(isToday ? Theme.accent : Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Load, last 7 days"))
        .accessibilityValue(Text(verbatim: days.map {
            "\($0.day.formatted(.dateTime.weekday(.wide))) \(Int($0.total.rounded()))"
        }.joined(separator: ", ")))
    }

    private func column(_ day: DayLoad, top: Double) -> some View {
        GeometryReader { geo in
            // Room above the tallest bar for the match's ball.
            let height = geo.size.height - 12
            let isToday = Calendar.current.isDateInToday(day.day)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if day.match > 0 {
                    Image(systemName: "soccerball").font(.system(size: 9)).foregroundStyle(Theme.activity(.match))
                }
                VStack(spacing: 0) {
                    if day.total <= 0 {
                        if isToday {
                            Theme.accent.opacity(0.15).frame(height: 12)
                        } else {
                            Capsule().fill(Theme.divider).frame(height: 3)
                        }
                    } else {
                        if day.match > 0 {
                            Rectangle().fill(Theme.activity(.match)).frame(height: max(3, height * day.match / top))
                        }
                        if day.training > 0 {
                            Rectangle().fill(Theme.activity(.training)).frame(height: max(3, height * day.training / top))
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 3))
                // Today's bar is outlined, as in the design.
                .overlay {
                    if isToday {
                        RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.accent, lineWidth: 1.5)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// A small pitch with the days to the kickoff in the centre circle.
struct MatchCountdownPitch: View {
    let kickoff: Date

    var body: some View {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()),
                                                   to: Calendar.current.startOfDay(for: kickoff)).day ?? 0
        ZStack {
            PitchLines()
                .stroke(Theme.onPitch.opacity(0.35), lineWidth: 1.5)
                .background(Theme.pitch, in: RoundedRectangle(cornerRadius: 6))
            Circle()
                .fill(Theme.pitch)
                .overlay(Circle().stroke(Theme.onPitch.opacity(0.35), lineWidth: 1.5))
                .frame(width: 52, height: 52)
            Group {
                if days <= 0 {
                    Text("Today")
                } else {
                    Text("\(days) days")
                }
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Theme.heat)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 6)
        }
        .frame(width: 112, height: 72)
        .accessibilityElement(children: .combine)
    }
}

/// Outline, halfway line and both penalty areas of a pitch filling the rect.
struct PitchLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRoundedRect(in: rect.insetBy(dx: 0.75, dy: 0.75), cornerSize: CGSize(width: 6, height: 6))
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        let boxWidth = rect.width * 0.13
        let boxTop = rect.minY + rect.height * 0.28
        let boxBottom = rect.maxY - rect.height * 0.28
        path.move(to: CGPoint(x: rect.minX, y: boxTop))
        path.addLine(to: CGPoint(x: rect.minX + boxWidth, y: boxTop))
        path.addLine(to: CGPoint(x: rect.minX + boxWidth, y: boxBottom))
        path.addLine(to: CGPoint(x: rect.minX, y: boxBottom))
        path.move(to: CGPoint(x: rect.maxX, y: boxTop))
        path.addLine(to: CGPoint(x: rect.maxX - boxWidth, y: boxTop))
        path.addLine(to: CGPoint(x: rect.maxX - boxWidth, y: boxBottom))
        path.addLine(to: CGPoint(x: rect.maxX, y: boxBottom))
        return path
    }
}

/// Tonight's bedtime on an hour track, with the usual fall-asleep time and last night's.
struct NightTrack: View {
    let bedtime: Date
    /// Minutes after midnight.
    let usualFallAsleep: Int?
    let lastNight: Date?

    private var calendar: Calendar { .current }

    var body: some View {
        let bed = minuteOfDay(bedtime)
        let usual = usualFallAsleep.map { offset($0, from: bed) }
        let last = lastNight.map { offset(minuteOfDay($0), from: bed) }
        let (low, high) = hourRange([0] + [usual, last].compactMap { $0 }, bed: bed)
        let span = Double(high - low)
        return VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                let width = geo.size.width
                let x = { (minutes: Int) -> CGFloat in width * CGFloat(minutes - low) / CGFloat(span) }
                ZStack(alignment: .topLeading) {
                    Capsule().fill(Theme.sleepTintBorder).frame(width: width, height: 8).offset(y: 14)
                    ForEach(Array(stride(from: low, through: high, by: 60)), id: \.self) { tick in
                        Text(hourLabel(bed + tick))
                            .font(.caption2)
                            .foregroundStyle(Theme.secondary)
                            .fixedSize()
                            .frame(width: 40)
                            .position(x: min(max(x(tick), 12), width - 12), y: 40)
                    }
                    if let usual {
                        Circle().stroke(Theme.sleepCore, lineWidth: 3).frame(width: 18, height: 18).position(x: x(usual), y: 18)
                    }
                    if let last {
                        dot(Theme.heart, size: 10).position(x: x(last), y: 18)
                    }
                    Capsule().fill(Theme.accent).frame(width: 3, height: 26).position(x: x(0), y: 18)
                }
            }
            .frame(height: 48)
            HStack(spacing: 12) {
                legend(Theme.accent, Text("Bedtime"))
                if usual != nil { legend(Theme.sleepCore, Text("Usual"), ring: true) }
                if last != nil { legend(Theme.heart, Text("Last night")) }
            }
            .font(.caption)
            .foregroundStyle(Theme.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: accessibilityText))
    }

    private var accessibilityText: String {
        var parts = ["\(String(localized: "Bedtime")) \(clock(minuteOfDay(bedtime)))"]
        if let usualFallAsleep { parts.append("\(String(localized: "Usual")) \(clock(usualFallAsleep))") }
        if let lastNight { parts.append("\(String(localized: "Last night")) \(clock(minuteOfDay(lastNight)))") }
        return parts.joined(separator: ", ")
    }

    private func dot(_ color: Color, size: CGFloat) -> some View {
        Circle().fill(color).overlay(Circle().stroke(Theme.surface, lineWidth: 2)).frame(width: size, height: size)
    }

    private func legend(_ color: Color, _ label: Text, ring: Bool = false) -> some View {
        HStack(spacing: 4) {
            if ring {
                Circle().stroke(color, lineWidth: 2).frame(width: 10, height: 10)
            } else {
                Circle().fill(color).frame(width: 8, height: 8)
            }
            label
        }
    }

    /// Whole hours around the marks (minutes from the bedtime), with 45 minutes of margin and at least three hours.
    private func hourRange(_ marks: [Int], bed: Int) -> (Int, Int) {
        var low = ((marks.min() ?? 0) - 45 + bed).floorHour - bed
        var high = ((marks.max() ?? 0) + 45 + bed).ceilHour - bed
        if high - low < 180 {
            low -= 60
            high += 60
        }
        return (low, high)
    }

    private func minuteOfDay(_ date: Date) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// Minutes from the bedtime, the shorter way round midnight.
    private func offset(_ minute: Int, from bed: Int) -> Int {
        var delta = minute - bed
        while delta < -720 { delta += 1440 }
        while delta >= 720 { delta -= 1440 }
        return delta
    }

    private func hourLabel(_ minute: Int) -> String {
        let normalized = ((minute % 1440) + 1440) % 1440
        let date = calendar.date(bySettingHour: normalized / 60, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)))
    }

    private func clock(_ minute: Int) -> String {
        ScheduleFormat.time(minutes: ((minute % 1440) + 1440) % 1440, language: .current)
    }
}

private extension Int {
    var floorHour: Int { Int((Double(self) / 60).rounded(.down)) * 60 }
    var ceilHour: Int { Int((Double(self) / 60).rounded(.up)) * 60 }
}
