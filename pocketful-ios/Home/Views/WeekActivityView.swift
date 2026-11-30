import SwiftUI

/// A row of seven dots for this week, filled on days the user reflected or journaled, with their streak.
struct WeekActivityView: View {
    /// The seven days to show, each at the start of its day.
    let days: [Date]

    /// The start of each day the user reflected or journaled.
    let activeDays: Set<Date>

    /// Nil while loading, so "Start a streak today" doesn't flash before the real count.
    let streak: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    DayDot(day: day, isActive: activeDays.contains(day))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.white)
        )
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.textPrimary)

            Text("Your Week")
                .font(.system(size: 16))
                .foregroundStyle(.textPrimary)
                .fontWeight(.medium)

            Spacer()

            if let streak {
                Text(streakText(streak))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary.opacity(0.5))
            }
        }
    }

    private func streakText(_ streak: Int) -> String {
        switch streak {
        case 0: return "Start a streak today"
        case 1: return "1 day streak"
        default: return "\(streak) day streak"
        }
    }
}

/// One day's dot: filled if the user was active, dashed if it's today and they haven't been yet.
private struct DayDot: View {
    let day: Date
    let isActive: Bool

    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        VStack(spacing: 6) {
            dot
                .frame(width: 30, height: 30)

            Text(day.formatted(.dateTime.weekday(.narrow)))
                .font(.system(size: 12, weight: isToday ? .bold : .medium))
                .foregroundStyle(.textPrimary.opacity(isToday ? 1 : 0.5))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide))), \(isActive ? "active" : "not active")")
    }

    @ViewBuilder
    private var dot: some View {
        if isActive {
            Circle()
                .fill(.appGreen)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.textOffWhite)
                }
        } else if isToday {
            Circle()
                .strokeBorder(.appGreen, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
        } else {
            Circle()
                .fill(.appGreen.opacity(0.1))
        }
    }
}

#Preview {
    let today = Calendar.current.startOfDay(for: .now)
    let days = (-3..<4).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
    WeekActivityView(days: days, activeDays: Set(days.prefix(3)), streak: 3)
        .padding()
        .background(.appBackground)
}
