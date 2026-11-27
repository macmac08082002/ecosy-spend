/**
 * Ecosy Spend — Smart Notification Scheduler & Firebase Telemetry Safe Wrapper
 *
 * Enforces Studio Retention & Privacy Ethics:
 * 1. Quiet Hours strictly respected: 22:00 – 07:30 local time (never wakes users at night).
 * 2. High-value alerts only: Free-Trial/Bill T-3 & T-1 alerts, 80%/100% category budget alerts,
 *    and 20:30 evening check-in (suppressed automatically if user already logged today).
 * 3. Firebase Analytics / Crashlytics / FCM degrade safely with zero crash when native config
 *    files (`google-services.json` / `GoogleService-Info.plist`) are not yet attached.
 */

import { evaluateAndSortBills, type RecurringBill } from '../core/bills';
import { t, type AppLocale } from '../core/i18n';
import { formatMoney, type CurrencyCode } from '../core/money';
import { getRuntimeConfig } from '../config/env';

export const QUIET_HOURS_START_MINUTE = 22 * 60; // 22:00
export const QUIET_HOURS_END_MINUTE = 7 * 60 + 30; // 07:30

export type NotificationKind =
  | 'bill_trial_alert'
  | 'evening_checkin'
  | 'budget_threshold'
  | 'weekly_digest';

export interface ScheduledNotification {
  readonly id: string;
  readonly kind: NotificationKind;
  readonly title: string;
  readonly body: string;
  readonly scheduledAtIso: string;
  readonly deepLink: string;
}

export type AnalyticsEventName =
  | 'onboarding_completed'
  | 'first_expense_logged'
  | 'first_bill_added'
  | 'ad_rewarded_completed'
  | 'paywall_viewed'
  | 'iap_purchased';

export interface NotificationPlanInput {
  readonly locale: AppLocale;
  readonly bills: readonly RecurringBill[];
  readonly referenceDate: Date;
  readonly hasLoggedToday: boolean;
  readonly eveningReminderEnabled: boolean;
  readonly eveningReminderHour?: number;
  readonly eveningReminderMinute?: number;
}

export function isWithinQuietHours(date: Date): boolean {
  const minutes = date.getHours() * 60 + date.getMinutes();
  return minutes >= QUIET_HOURS_START_MINUTE || minutes < QUIET_HOURS_END_MINUTE;
}

/**
 * If a scheduled notification falls inside Quiet Hours (22:00 – 07:30 local time),
 * deterministically shifts it to 07:30 of the next awake morning.
 */
export function enforceQuietHours(candidate: Date): Date {
  const result = new Date(candidate.getTime());
  const minutes = result.getHours() * 60 + result.getMinutes();

  if (minutes >= QUIET_HOURS_START_MINUTE) {
    result.setDate(result.getDate() + 1);
    result.setHours(7, 30, 0, 0);
  } else if (minutes < QUIET_HOURS_END_MINUTE) {
    result.setHours(7, 30, 0, 0);
  }

  return result;
}

/**
 * Generates the prioritized local notification queue for the current day.
 */
export function buildSmartNotificationPlan(input: NotificationPlanInput): ScheduledNotification[] {
  const notifications: ScheduledNotification[] = [];
  const sortedBills = evaluateAndSortBills(input.bills, input.referenceDate);

  // 1. Bill & Free-Trial T-3 / T-1 Alerts (scheduled for 09:00 local time, shifted if quiet hours)
  for (const item of sortedBills) {
    if (!item.shouldTriggerReminder) continue;
    const fireTime = new Date(input.referenceDate.getTime());
    fireTime.setHours(9, 0, 0, 0);
    const safeTime = enforceQuietHours(fireTime);
    const formattedAmount = formatMoney(item.bill.amountMinor, item.bill.currencyCode);

    const body =
      item.daysLeft <= 0
        ? t(input.locale, 'home.upcomingDueToday', {
            title: item.bill.title,
            amount: formattedAmount,
          })
        : item.bill.isFreeTrial
          ? t(input.locale, 'home.upcomingTrialDays', {
              title: item.bill.title,
              days: item.daysLeft,
              amount: formattedAmount,
            })
          : t(input.locale, 'home.upcomingDueDays', {
              title: item.bill.title,
              days: item.daysLeft,
              amount: formattedAmount,
            });

    notifications.push({
      id: `bill_${item.bill.id}_${item.daysLeft}`,
      kind: 'bill_trial_alert',
      title: t(input.locale, 'bills.title'),
      body,
      scheduledAtIso: safeTime.toISOString(),
      deepLink: 'ecosyspend://bills',
    });
  }

  // 2. Evening 20:30 Check-in (ONLY if user has NOT logged any transaction today!)
  if (input.eveningReminderEnabled && !input.hasLoggedToday) {
    const hour = input.eveningReminderHour ?? 20;
    const minute = input.eveningReminderMinute ?? 30;
    const evening = new Date(input.referenceDate.getTime());
    evening.setHours(hour, minute, 0, 0);
    const safeEvening = enforceQuietHours(evening);

    notifications.push({
      id: `checkin_${input.referenceDate.toISOString().slice(0, 10)}`,
      kind: 'evening_checkin',
      title: t(input.locale, 'app.name'),
      body:
        input.locale === 'vi'
          ? 'Hôm nay bạn có chi khoản nào không? Chạm để ghi nhanh trong 3 giây.'
          : 'Any spending to log today? Tap to record in 3 seconds.',
      scheduledAtIso: safeEvening.toISOString(),
      deepLink: 'ecosyspend://quick-log',
    });
  }

  return notifications;
}

/**
 * Evaluates whether a category budget has crossed the 80% warning or 100% limit threshold.
 */
export function evaluateBudgetThresholdAlert(params: {
  readonly locale: AppLocale;
  readonly categoryName: string;
  readonly spentMinor: number;
  readonly budgetMinor: number;
  readonly currency: CurrencyCode;
  readonly now?: Date;
}): ScheduledNotification | null {
  if (params.budgetMinor <= 0) return null;
  const percent = Math.round((params.spentMinor * 100) / params.budgetMinor);
  if (percent < 80) return null;

  const remainingMinor = Math.max(0, params.budgetMinor - params.spentMinor);
  const safeTime = enforceQuietHours(params.now ?? new Date());
  const remFormatted = formatMoney(remainingMinor, params.currency);

  const body =
    params.locale === 'vi'
      ? percent >= 100
        ? `${params.categoryName} đã vượt ngân sách tháng (${percent}%).`
        : `${params.categoryName} đã dùng ${percent}% ngân sách — còn ${remFormatted}.`
      : percent >= 100
        ? `${params.categoryName} has exceeded its monthly budget (${percent}%).`
        : `${params.categoryName} reached ${percent}% of monthly budget — ${remFormatted} left.`;

  return {
    id: `budget_${params.categoryName.toLowerCase().replace(/\s+/g, '_')}_${percent >= 100 ? '100' : '80'}`,
    kind: 'budget_threshold',
    title: t(params.locale, 'insights.budgetEnvelopes'),
    body,
    scheduledAtIso: safeTime.toISOString(),
    deepLink: 'ecosyspend://insights',
  };
}

export function getWeeklyDigestFcmTopic(locale: AppLocale): 'weekly_digest_en' | 'weekly_digest_vi' {
  return locale === 'vi' ? 'weekly_digest_vi' : 'weekly_digest_en';
}

/**
 * Safe Firebase Analytics & Crashlytics telemetry facade.
 * Buffers events cleanly in memory and never throws when native Firebase SDK is unconfigured.
 */
class TelemetryBridge {
  private readonly eventLog: Array<{
    readonly name: AnalyticsEventName;
    readonly params: Readonly<Record<string, string | number | boolean>>;
    readonly timestamp: string;
  }> = [];

  track(
    name: AnalyticsEventName,
    params: Readonly<Record<string, string | number | boolean>> = {},
  ): void {
    const cfg = getRuntimeConfig();
    this.eventLog.push({ name, params, timestamp: new Date().toISOString() });
    if (this.eventLog.length > 200) {
      this.eventLog.shift();
    }
    if (!cfg.firebase.enabled) {
      return;
    }
    // Native @react-native-firebase/analytics hook attaches here once google-services.json is present.
  }

  recordNonFatalError(context: string, error: unknown): void {
    const cfg = getRuntimeConfig();
    if (!cfg.firebase.enabled) {
      return;
    }
    void context;
    void error;
  }

  getRecentEvents() {
    return [...this.eventLog];
  }
}

export const telemetry = new TelemetryBridge();
