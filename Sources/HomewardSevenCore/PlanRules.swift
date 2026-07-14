import Foundation

public enum PlanRules {
    public static func canCreateTask(from item: PlanItem) -> Bool {
        item.reviewState == .confirmed && item.dueDate != nil
    }

    public static func canCreateNotification(from item: PlanItem) -> Bool {
        canCreateTask(from: item) && item.notificationEnabled
    }

    public static func canActivateBoard(_ plan: ReturnHomePlan) -> Bool {
        plan.teachBackConfirmed && !plan.items.isEmpty && plan.items.allSatisfy {
            $0.reviewState == .confirmed || $0.category == .questions
        }
    }

    public static func lane(for item: PlanItem, now: Date = Date(), calendar: Calendar = .current) -> BoardLane {
        if item.category == .questions || item.reviewState != .confirmed { return .questions }
        guard let dueDate = item.dueDate else { return .upcoming }
        return calendar.isDate(dueDate, inSameDayAs: now) ? .today : .upcoming
    }

    public static func sevenDayItems(in plan: ReturnHomePlan, calendar: Calendar = .current) -> [PlanItem] {
        let end = calendar.date(byAdding: .day, value: 7, to: plan.createdAt) ?? plan.createdAt
        return plan.items.filter { item in
            guard let dueDate = item.dueDate else { return true }
            return dueDate >= plan.createdAt && dueDate <= end
        }
    }
}
