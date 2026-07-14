import Foundation
import UserNotifications

final class ReminderScheduler {
    func schedule(id: UUID, title: String, date: Date, completion: @escaping (Bool) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { completion(false); return }
            let content = UNMutableNotificationContent()
            content.title = "Confirmed return-home task"
            content.body = title
            content.sound = .default
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
            center.add(request) { error in completion(error == nil) }
        }
    }

    func cancel(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }
}
