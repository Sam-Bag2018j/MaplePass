//
//  ReminderService.swift
//  DiscoverCanadaPrep
//
//  Daily local study reminder (no server, no network).
//

import Foundation
import UserNotifications

enum ReminderService {
    private static let id = "daily-study-reminder"

    static func enable(hour: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted { schedule(hour: hour) }
        return granted
    }

    static func schedule(hour: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "Time to study 🍁"
        content.body = "A few minutes a day gets you citizenship-ready. Tap to practise."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
