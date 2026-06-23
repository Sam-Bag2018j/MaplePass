//
//  ExamTimerController.swift
//  DiscoverCanadaPrep
//
//  Date-based countdown for timed mock exams. Because it computes remaining
//  time from an absolute end date, it stays accurate across view redraws and
//  app backgrounding — call `refresh()` when returning to the foreground.
//

import Foundation
import Observation

@Observable
final class ExamTimerController {
    private(set) var remaining: Int = 0
    private(set) var isExpired = false
    private(set) var totalSeconds: Int = 0

    private var endDate: Date?
    private var timer: Timer?

    var fractionElapsed: Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, Double(totalSeconds - remaining) / Double(totalSeconds)))
    }

    func start(seconds: Int) {
        totalSeconds = seconds
        endDate = Date().addingTimeInterval(TimeInterval(seconds))
        isExpired = false
        tick()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    /// Recompute remaining time (e.g. after returning from the background).
    func refresh() { tick() }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard let endDate else { return }
        let r = Int(ceil(endDate.timeIntervalSinceNow))
        if r <= 0 {
            remaining = 0
            if !isExpired { isExpired = true }
            stop()
        } else {
            remaining = r
        }
    }

    deinit { timer?.invalidate() }
}
