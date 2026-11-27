/// Quiet-Hours & Bill/Evening Reminder Scheduler for Ecosy Spend.
///
/// Respects Quiet Hours (`22:00 – 07:30`): any reminder scheduled inside the
/// quiet window is deterministically shifted to `07:30` the following morning.
/// Evening log reminder (`20:30`) auto-silences if user already logged today.
library;

import '../core/bills.dart';

class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.kind,
  });

  final String id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String kind; // bill_t3 | bill_t1 | evening_log
}

class NotificationService {
  NotificationService._();

  static const int quietStartHour = 22;
  static const int quietStartMinute = 0;
  static const int quietEndHour = 7;
  static const int quietEndMinute = 30;

  static bool isInQuietHours(DateTime dt) {
    final mins = dt.hour * 60 + dt.minute;
    final startMins = quietStartHour * 60 + quietStartMinute; // 1320
    final endMins = quietEndHour * 60 + quietEndMinute; // 450
    return mins >= startMins || mins < endMins;
  }

  /// Shifts timestamps inside `22:00–07:30` to `07:30` next wake boundary.
  static DateTime applyQuietHours(DateTime candidate, {bool quietHoursEnabled = true}) {
    if (!quietHoursEnabled || !isInQuietHours(candidate)) {
      return candidate;
    }
    final mins = candidate.hour * 60 + candidate.minute;
    if (mins >= quietStartHour * 60 + quietStartMinute) {
      final nextDay = candidate.add(const Duration(days: 1));
      return DateTime(nextDay.year, nextDay.month, nextDay.day, quietEndHour, quietEndMinute);
    }
    return DateTime(candidate.year, candidate.month, candidate.day, quietEndHour, quietEndMinute);
  }

  static List<ScheduledReminder> buildBillReminders(
    Iterable<RecurringBillModel> bills, {
    required DateTime now,
    required bool quietHoursEnabled,
    required bool isVi,
  }) {
    final out = <ScheduledReminder>[];
    for (final bill in bills) {
      if (!bill.isActive) continue;
      if (bill.remindT3) {
        final t3 = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month,
          bill.nextDueDate.day - 3,
          9,
          0,
        );
        final adjusted = applyQuietHours(t3, quietHoursEnabled: quietHoursEnabled);
        if (adjusted.isAfter(now)) {
          out.add(
            ScheduledReminder(
              id: '${bill.id}_t3',
              title: isVi ? 'Sắp đến hạn: ${bill.name}' : 'Upcoming bill: ${bill.name}',
              body: isVi
                  ? 'Còn 3 ngày nữa đến hạn ${bill.name}.'
                  : '${bill.name} renews in 3 days.',
              scheduledAt: adjusted,
              kind: 'bill_t3',
            ),
          );
        }
      }
      if (bill.remindT1) {
        final t1 = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month,
          bill.nextDueDate.day - 1,
          9,
          0,
        );
        final adjusted = applyQuietHours(t1, quietHoursEnabled: quietHoursEnabled);
        if (adjusted.isAfter(now)) {
          out.add(
            ScheduledReminder(
              id: '${bill.id}_t1',
              title: isVi
                  ? (bill.isFreeTrial ? 'Trial sắp trừ tiền: ${bill.name}' : 'Ngày mai đến hạn: ${bill.name}')
                  : (bill.isFreeTrial ? 'Trial ending tomorrow: ${bill.name}' : 'Due tomorrow: ${bill.name}'),
              body: isVi
                  ? 'Còn 1 ngày trước khi ${bill.name} gia hạn.'
                  : '1 day left before ${bill.name} renews.',
              scheduledAt: adjusted,
              kind: 'bill_t1',
            ),
          );
        }
      }
    }
    out.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return out;
  }

  static ScheduledReminder? buildEveningReminder({
    required DateTime now,
    required bool enabled,
    required bool hasLoggedToday,
    required bool quietHoursEnabled,
    required bool isVi,
  }) {
    if (!enabled || hasLoggedToday) return null;
    final candidate = DateTime(now.year, now.month, now.day, 20, 30);
    if (!candidate.isAfter(now)) return null;
    return ScheduledReminder(
      id: 'evening_${now.year}_${now.month}_${now.day}',
      title: isVi ? 'Chốt sổ hôm nay (3 giây)' : 'Wrap up today (3 seconds)',
      body: isVi
          ? 'Bạn chưa ghi chi tiêu hôm nay. Chạm để cập nhật nhanh.'
          : 'No expenses logged yet today. Tap to log in 3 seconds.',
      scheduledAt: applyQuietHours(candidate, quietHoursEnabled: quietHoursEnabled),
      kind: 'evening_log',
    );
  }
}
