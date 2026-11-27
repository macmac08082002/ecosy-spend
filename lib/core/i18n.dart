/// Complete bilingual dictionary (Vietnamese `vi` & English `en`) for Ecosy Spend.
///
/// Strict Anti-AI-Slop standard: 0 emojis, 0 hype slogans, crisp editorial finance copy.
library;

enum AppLocale {
  vi('vi'),
  en('en');

  const AppLocale(this.code);
  final String code;

  static AppLocale fromCode(String code) =>
      code.toLowerCase() == 'en' ? AppLocale.en : AppLocale.vi;
}

class AppStrings {
  const AppStrings(this.locale);

  final AppLocale locale;

  bool get isVi => locale == AppLocale.vi;

  // Brand & Navigation
  String get appName => 'Ecosy Spend';
  String get brandTag => 'ECOSY SPEND · OFFLINE-FIRST';
  String get navLedger => isVi ? 'Sổ chi tiêu' : 'Ledger';
  String get navBills => isVi ? 'Hóa đơn' : 'Bills';
  String get navInsights => isVi ? 'Phân tích' : 'Insights';
  String get navSettings => isVi ? 'Cài đặt' : 'Settings';

  // Common actions
  String get skip => isVi ? 'Bỏ qua' : 'Skip';
  String get cancel => isVi ? 'Hủy' : 'Cancel';
  String get save => isVi ? 'Lưu' : 'Save';
  String get delete => isVi ? 'Xóa' : 'Delete';
  String get undo => isVi ? 'Hoàn tác' : 'Undo';
  String get retry => isVi ? 'Thử lại' : 'Retry';
  String get done => isVi ? 'Xong' : 'Done';
  String get close => isVi ? 'Đóng' : 'Close';
  String get add => isVi ? 'Thêm' : 'Add';
  String get edit => isVi ? 'Sửa' : 'Edit';
  String get confirm => isVi ? 'Xác nhận' : 'Confirm';
  String get search => isVi ? 'Tìm dịch vụ...' : 'Search services...';

  // S1 Onboarding
  String get s1Title =>
      isVi ? 'Kiểm soát dòng tiền trong 20 giây' : 'Master your cash flow in 20 seconds';
  String get s1Subtitle => isVi
      ? 'Dữ liệu lưu hoàn toàn trên máy. Không cần tài khoản ngân hàng.'
      : '100% local SQLite storage. Zero login, zero bank linking.';
  String get s1StepCurrency => isVi ? '1. Tiền tệ chính' : '1. Primary currency';
  String get s1StepBudget => isVi ? '2. Ngân sách tháng mục tiêu' : '2. Monthly spending target';
  String get s1BudgetError => isVi
      ? 'Vui lòng nhập ngân sách lớn hơn 0'
      : 'Please enter a monthly budget greater than 0';
  String get s1StepBills =>
      isVi ? '3. Chọn nhanh hóa đơn & thuê bao cố định' : '3. Quick-pick recurring bills';
  String get s1AhaLabel =>
      isVi ? 'TỔNG CHI CỐ ĐỊNH MỖI NĂM' : 'ANNUAL RECURRING COMMITMENT';
  String get s1AhaReminder => isVi
      ? 'Tự động nhắc trước 3 ngày và 1 ngày trước khi bị trừ tiền.'
      : 'Automatic reminders 3 days and 1 day before renewal.';
  String get s1AhaEmpty => isVi
      ? 'Chưa chọn khoản định kỳ — bạn có thể thêm bất kỳ lúc nào ở tab Hóa đơn.'
      : 'No recurring bills selected yet — you can add them anytime in Bills.';
  String get s1Cta => isVi ? 'Bắt đầu ghi chép' : 'Start tracking';

  // S2 Home Ledger
  String get s2AllWallets => isVi ? 'Tất cả ví' : 'All wallets';
  String get s2SafeToSpend => isVi ? 'CÒN AN TOÀN THÁNG NÀY' : 'SAFE TO SPEND THIS MONTH';
  String get s2OverBudget => isVi ? 'VƯỢT NGÂN SÁCH THÁNG NÀY' : 'OVER BUDGET THIS MONTH';
  String s2DaysLeft(int d) => isVi ? 'Còn $d ngày' : '$d days left';
  String s2DailyPace(String formatted) =>
      isVi ? 'An toàn chi mỗi ngày: $formatted/ngày' : 'Daily safe pace: $formatted/day';
  String get s2DailyExceeded =>
      isVi ? 'Đã vượt hạn mức tháng — cân nhắc cắt giảm khoản không thiết yếu' : 'Monthly budget exceeded — pause non-essential spend';
  String get s2Income => isVi ? 'Thu nhập' : 'Income';
  String get s2Expense => isVi ? 'Chi tiêu' : 'Expense';
  String get s2Net => isVi ? 'Cân đối' : 'Net';
  String get s2Today => isVi ? 'HÔM NAY' : 'TODAY';
  String get s2Yesterday => isVi ? 'HÔM QUA' : 'YESTERDAY';
  String get s2EmptyTitle => isVi ? 'Chưa có giao dịch tháng này' : 'No transactions this month';
  String get s2EmptyBody => isVi
      ? 'Chạm nút bên dưới để ghi khoản chi đầu tiên trong 3 giây.'
      : 'Tap below to log your first expense in under 3 seconds.';
  String get s2EmptyCta => isVi ? 'Ghi giao dịch đầu tiên' : 'Log first transaction';
  String get s2DeletedToast => isVi ? 'Đã xóa giao dịch' : 'Transaction deleted';
  String s2AlertStrip(String name, int days, String amount) {
    if (days <= 0) {
      return isVi ? '$name đến hạn hôm nay · $amount' : '$name due today · $amount';
    }
    if (days == 1) {
      return isVi ? '$name gia hạn sau 1 ngày · $amount' : '$name renews in 1 day · $amount';
    }
    return isVi ? '$name gia hạn sau $days ngày · $amount' : '$name renews in $days days · $amount';
  }

  // S3 Quick-Log Sheet
  String get s3Expense => isVi ? 'Chi tiêu' : 'Expense';
  String get s3Income => isVi ? 'Thu nhập' : 'Income';
  String get s3Transfer => isVi ? 'Chuyển ví' : 'Transfer';
  String get s3SaveTx => isVi ? 'Lưu giao dịch' : 'Save transaction';
  String get s3NoteHint =>
      isVi ? 'Ghi chú nhanh (không bắt buộc)...' : 'Quick note (optional)...';
  String get s3ErrDivZero => isVi ? 'Không thể chia cho 0' : 'Cannot divide by zero';
  String get s3ErrZero =>
      isVi ? 'Vui lòng nhập số tiền lớn hơn 0' : 'Enter an amount greater than 0';
  String get s3ErrSyntax => isVi ? 'Biểu thức không hợp lệ' : 'Invalid math expression';
  String get s3TargetWallet => isVi ? 'Ví đích' : 'Destination wallet';
  String get s3SavedToast => isVi ? 'Đã lưu giao dịch' : 'Transaction saved';

  // S4 Bills & Trial Radar
  String get s4Title => isVi ? 'Hóa đơn & Dùng thử' : 'Bills & Trial Radar';
  String get s4MonthlyBurn => isVi ? 'CHI ĐỊNH KỲ / THÁNG' : 'MONTHLY FIXED';
  String get s4AnnualBurn => isVi ? 'ƯỚC TÍNH CẢ NĂM' : 'ANNUAL PROJECTION';
  String get s4FilterAll => isVi ? 'Tất cả' : 'All';
  String get s4FilterTrials => isVi ? 'Gói dùng thử' : 'Free Trials';
  String get s4FilterBills => isVi ? 'Hóa đơn' : 'Bills';
  String get s4TrialsHeading => isVi ? 'GÓI DÙNG THỬ SẮP HẾT HẠN' : 'FREE TRIALS ENDING SOON';
  String get s4BillsHeading => isVi ? 'HÓA ĐƠN & THUÊ BAO ĐỊNH KỲ' : 'RECURRING BILLS';
  String get s4MarkPaid => isVi ? 'Ghi đã trả' : 'Mark paid';
  String get s4CancelTrial => isVi ? 'Đã hủy trial' : 'Mark cancelled';
  String get s4AddBill => isVi ? 'Thêm hóa đơn' : 'Add bill';
  String get s4CatalogTab => isVi ? 'Danh mục 20 dịch vụ' : '20-Service Catalog';
  String get s4CustomTab => isVi ? 'Tự nhập' : 'Custom';
  String get s4FreeTrialSwitch =>
      isVi ? 'Đây là gói dùng thử miễn phí (Free Trial)' : 'This is a Free Trial (cancel before charge)';
  String get s4NameLabel => isVi ? 'Tên dịch vụ / hóa đơn' : 'Service or bill name';
  String get s4AmountLabel => isVi ? 'Số tiền mỗi kỳ' : 'Amount per cycle';
  String get s4CycleMonthly => isVi ? 'Hàng tháng' : 'Monthly';
  String get s4CycleYearly => isVi ? 'Hàng năm' : 'Yearly';
  String get s4CycleWeekly => isVi ? 'Hàng tuần' : 'Weekly';
  String get s4DueInDays => isVi ? 'Số ngày nữa đến hạn' : 'Days until due';
  String get s4EmptyTitle => isVi ? 'Chưa theo dõi hóa đơn nào' : 'No bills tracked yet';
  String get s4EmptyBody => isVi
      ? 'Thêm gói dùng thử hoặc hóa đơn định kỳ để Ecosy nhắc trước 3 ngày.'
      : 'Add free trials or recurring bills to get T-3 and T-1 alerts.';
  String get s4EmptyCta => isVi ? 'Chọn từ danh mục phổ biến' : 'Browse popular catalog';
  String s4Countdown(int days) {
    if (days < 0) return isVi ? 'Quá hạn ${-days}d' : '${-days}d overdue';
    if (days == 0) return isVi ? 'Hôm nay' : 'Today';
    return isVi ? 'Còn ${days}d' : '${days}d left';
  }
  String s4PaidToast(String name) =>
      isVi ? 'Đã ghi nhận thanh toán $name & chuyển kỳ sau' : 'Logged $name payment & advanced due date';
  String s4CancelledToast(String name) =>
      isVi ? 'Đã đánh dấu hủy gói dùng thử $name' : 'Marked $name free trial as cancelled';

  // S5 Insights & Budgets
  String get s5Title => isVi ? 'Phân tích' : 'Insights';
  String get s5Week => isVi ? 'Tuần' : 'Week';
  String get s5Month => isVi ? 'Tháng' : 'Month';
  String get s5Year => isVi ? 'Năm' : 'Year';
  String get s5DonutTitle => isVi ? 'Phân bổ chi tiêu' : 'Spending breakdown';
  String get s5TotalSpend => isVi ? 'TỔNG CHI' : 'TOTAL SPEND';
  String get s5TrendTitle => isVi ? 'Xu hướng 6 tháng' : '6-month trend';
  String get s5BudgetsTitle => isVi ? 'Ngân sách danh mục' : 'Category budgets';
  String get s5NearLimit => isVi ? 'Sắp chạm trần' : 'Near limit';
  String get s5OverLimit => isVi ? 'Vượt hạn mức' : 'Over limit';
  String get s5SetLimit => isVi ? 'Đặt hạn mức' : 'Set limit';
  String get s5ExportCsv => isVi ? 'Xuất CSV (UTF-8)' : 'Export CSV (UTF-8)';
  String get s5BackupJson => isVi ? 'Sao lưu JSON' : 'Backup JSON';
  String get s5EmptyTitle => isVi ? 'Chưa đủ dữ liệu phân tích' : 'Not enough data yet';
  String get s5EmptyBody => isVi
      ? 'Ghi vài giao dịch đầu tiên để xem biểu đồ phân bổ và xu hướng 6 tháng.'
      : 'Log a few expenses to see your breakdown and 6-month trend.';
  String get s5RewardedTitle => isVi ? 'Mở khóa xuất CSV sạch' : 'Unlock Clean CSV Export';
  String get s5RewardedBody => isVi
      ? 'Xem 1 quảng cáo thưởng ngắn (Test Ad) để mở khóa xuất CSV trong 24 giờ, hoặc nâng cấp Ecosy Pro vĩnh viễn.'
      : 'Watch a short rewarded test ad to unlock CSV export for 24 hours, or upgrade to Ecosy Pro.';
  String get s5WatchRewarded => isVi ? 'Mở khóa 24h (Test Ad)' : 'Unlock 24h (Test Ad)';
  String get s5GoPro => isVi ? 'Nâng cấp Ecosy Pro' : 'Upgrade to Ecosy Pro';

  // S6 Paywall
  String get s6Badge => 'ECOSY PRO';
  String get s6Title =>
      isVi ? 'Làm chủ tài chính.\nKhông xao nhãng.' : 'Own your finances.\nZero distractions.';
  String get s6Subtitle => isVi
      ? 'Một lần nâng cấp gọn gàng — không quảng cáo, không giới hạn ví và báo cáo.'
      : 'One clean upgrade — zero ads, unlimited wallets, instant CSV reports.';
  String get s6Benefit1 => isVi ? 'Gỡ bỏ 100% quảng cáo trên toàn ứng dụng' : 'Remove 100% of ads across the entire app';
  String get s6Benefit2 => isVi ? 'Không giới hạn Ví & Đa tiền tệ tự động' : 'Unlimited wallets & multi-currency tracking';
  String get s6Benefit3 => isVi ? 'Xuất báo cáo CSV chuẩn Excel bất kỳ lúc nào' : 'Instant UTF-8 CSV exports anytime';
  String get s6Benefit4 => isVi ? 'Không giới hạn Radar Hóa đơn & Gói dùng thử' : 'Unlimited bill & free-trial radar alerts';
  String get s6Benefit5 => isVi ? 'Làm chủ 100% dữ liệu ngoại tuyến & Chủ đề cao cấp' : 'Full offline data ownership & studio themes';
  String get s6Lifetime => isVi ? 'Trọn đời (Lifetime)' : 'Lifetime';
  String get s6LifetimeBadge => isVi ? 'MUA 1 LẦN · DÙNG MÃI MÃI' : 'ONE-TIME · OWN FOREVER';
  String get s6Annual => isVi ? 'Theo năm (Annual)' : 'Annual';
  String get s6AnnualSub => isVi ? 'Tiết kiệm 45% · Gia hạn tự động qua Store' : 'Save 45% · Auto-renews via Store';
  String get s6Monthly => isVi ? 'Theo tháng (Monthly)' : 'Monthly';
  String get s6MonthlySub => isVi ? 'Hủy bất kỳ lúc nào qua Google Play / App Store' : 'Cancel anytime via Google Play / App Store';
  String get s6Cta => isVi ? 'Tiếp tục' : 'Continue';
  String get s6Restore => isVi ? 'Khôi phục giao dịch' : 'Restore Purchases';
  String get s6Terms => isVi ? 'Điều khoản' : 'Terms';
  String get s6Privacy => isVi ? 'Quyền riêng tư' : 'Privacy';
  String get s6ActiveTitle => isVi ? 'Ecosy Pro đang hoạt động' : 'Ecosy Pro Active';
  String get s6ActiveSub => isVi
      ? 'Cảm ơn bạn đã đồng hành cùng Ecosy Studio. Toàn bộ tính năng Pro đã mở khóa.'
      : 'Thank you for supporting Ecosy Studio. All Pro capabilities are unlocked.';
  String get s6StoreDisclaimer => isVi
      ? 'Thanh toán xử lý qua Apple App Store / Google Play. Gói định kỳ tự động gia hạn trừ khi hủy trước 24h.'
      : 'Payment is processed via Apple App Store / Google Play. Subscriptions renew unless cancelled 24h prior.';
  String get s6StoreUnavailable => isVi
      ? 'Google Play Billing / App Store hiện chưa sẵn sàng trên thiết bị này. Vui lòng cài ứng dụng từ cửa hàng chính thức để nâng cấp.'
      : 'Store Billing is unavailable on this device. Please install from Google Play or the App Store to upgrade.';
  String get s6SkuNotConfigured => isVi
      ? 'Gói Ecosy Pro đang được đồng bộ trên Google Play / App Store và chưa mở bán trên bản cài thử này.'
      : 'This Ecosy Pro plan is not active on Google Play / App Store for this test build yet.';
  String get s6PurchaseCanceled => isVi
      ? 'Giao dịch đã được hủy — chưa có khoản phí nào phát sinh.'
      : 'Purchase canceled — no charge was made.';
  String get s6PurchaseFailed => isVi
      ? 'Không thể hoàn tất giao dịch qua Store. Vui lòng thử lại sau.'
      : 'Could not complete the Store purchase. Please try again later.';
  String get s6PurchaseSuccess => isVi
      ? 'Chào mừng bạn đến với Ecosy Pro! Toàn bộ tính năng đã mở khóa.'
      : 'Welcome to Ecosy Pro! All Pro features are now unlocked.';
  String get s6RestoreNotFound => isVi
      ? 'Đã kiểm tra với Store — không tìm thấy giao dịch Ecosy Pro trước đó trên tài khoản này.'
      : 'Checked with Store — no prior Ecosy Pro purchases found on this account.';

  // S7 Settings
  String get s7Title => isVi ? 'Cài đặt' : 'Settings';
  String get s7SectionFinance => isVi ? 'TÀI CHÍNH & TỶ GIÁ' : 'FINANCE & FX';
  String get s7Currency => isVi ? 'Tiền tệ mặc định' : 'Default currency';
  String get s7MonthlyBudget => isVi ? 'Ngân sách tháng' : 'Monthly budget';
  String get s7FxCache => isVi ? 'Tỷ giá ngoại tuyến' : 'Offline FX cache';
  String get s7SyncLiveFx => isVi ? 'Đồng bộ tỷ giá trực tuyến' : 'Sync Live FX';
  String get s7FxSyncing =>
      isVi ? 'Đang đồng bộ tỷ giá từ api.ecosy.pro...' : 'Syncing live rates from api.ecosy.pro...';
  String get s7FxNeverSynced =>
      isVi ? 'Cache cục bộ · Chưa đồng bộ trực tuyến' : 'Local cache · Not synced online yet';
  String s7FxLastSynced(String formattedTime) =>
      isVi ? 'Cập nhật lúc $formattedTime' : 'Updated at $formattedTime';
  String s7FxReferenceRate(String vndFormatted) => '1 USD ≈ $vndFormatted';
  String get s7FxOfflineError => isVi
      ? 'Không có kết nối mạng — giữ nguyên tỷ giá lưu trên máy.'
      : 'Offline or server unreachable — keeping local cached rates.';
  String s7FxSyncedToast(String rateSummary) => isVi
      ? 'Đã đồng bộ tỷ giá trực tuyến ($rateSummary)'
      : 'Live FX rates synced ($rateSummary)';
  String s7FxPairsCount(int count) => isVi ? '$count cặp tiền' : '$count pairs';
  String get s7SectionAppearance => isVi ? 'GIAO DIỆN & TRẢI NGHIỆM' : 'APPEARANCE & CRAFT';
  String get s7Theme => isVi ? 'Chủ đề' : 'Theme';
  String get s7ThemeSystem => isVi ? 'Hệ thống' : 'System';
  String get s7ThemeLight => isVi ? 'Warm Paper (Sáng)' : 'Warm Paper (Light)';
  String get s7ThemeDark => isVi ? 'Obsidian Ink (Tối)' : 'Obsidian Ink (Dark)';
  String get s7Language => isVi ? 'Ngôn ngữ' : 'Language';
  String get s7Haptics => isVi ? 'Phản hồi rung (Haptics)' : 'Tactile haptics';
  String get s7SectionAlerts => isVi ? 'NHẮC LỊCH & GIỜ YÊN TĨNH' : 'ALERTS & QUIET HOURS';
  String get s7EveningReminder => isVi ? 'Nhắc chốt sổ buổi tối (20:30)' : 'Evening log reminder (20:30)';
  String get s7QuietHours => isVi ? 'Giờ yên tĩnh (22:00 – 07:30)' : 'Quiet hours (22:00 – 07:30)';
  String get s7SectionData => isVi ? 'LÀM CHỦ DỮ LIỆU' : 'DATA SOVEREIGNTY';
  String get s7ExportBackup => isVi ? 'Sao lưu cục bộ (JSON)' : 'Local backup (JSON)';
  String get s7ExportCsv => isVi ? 'Xuất sổ chi tiêu (CSV)' : 'Export ledger (CSV)';
  String get s7WipeData => isVi ? 'Xóa toàn bộ dữ liệu trên máy' : 'Erase all local data';
  String get s7WipeConfirm => isVi
      ? 'Hành động này sẽ xóa toàn bộ giao dịch và hóa đơn khỏi SQLite cục bộ. Không thể hoàn tác.'
      : 'This removes all transactions and bills from local SQLite storage. This cannot be undone.';
  String get s7SectionPrivacy => isVi ? 'QUYỀN RIÊNG TƯ & PHÁP LÝ' : 'PRIVACY & LEGAL';
  String get s7UmpConsent => isVi ? 'Tùy chọn quyền riêng tư quảng cáo (UMP)' : 'Ad privacy preferences (UMP)';
  String get s7Support => isVi ? 'Hỗ trợ (ecosy.pro/support)' : 'Support (ecosy.pro/support)';
  String get s7PrivacyLink => isVi ? 'Chính sách quyền riêng tư' : 'Privacy Policy';
  String get s7TermsLink => isVi ? 'Điều khoản sử dụng' : 'Terms of Service';
  String get s7VersionFooter => 'Ecosy Spend v1.0.0 · pro.ecosy.spend · Offline SQLite';

  // Error & Ad states
  String get errLoadTitle => isVi ? 'Không thể tải dữ liệu sổ' : 'Unable to load ledger data';
  String get errLoadBody => isVi
      ? 'Cơ sở dữ liệu cục bộ gặp sự cố tạm thời. Chạm thử lại để khôi phục.'
      : 'Local database encountered a temporary error. Tap retry to recover.';
  String get adLabel => 'AD';
  String get adChoices => 'AdChoices · Google Test Ad';
  String get adPreviewTitle =>
      isVi ? 'Không gian quảng cáo văn minh (Test Ad Unit)' : 'Respectful Ad Slot (Google Test Ad)';
  String get adPreviewSub =>
      isVi ? 'Ẩn hoàn toàn Ngày 0 và trên màn Bàn phím 3s.' : 'Never shown on Day 0 or on the 3s Keypad.';

  // Month display
  String formatMonthYear(int year, int month) {
    if (isVi) return 'T$month / $year';
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[(month - 1).clamp(0, 11)]} $year';
  }

  String categoryName(String id, String fallbackVi, String fallbackEn) =>
      isVi ? fallbackVi : fallbackEn;
}
