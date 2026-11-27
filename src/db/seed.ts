/**
 * Ecosy Spend — Default Offline Seed Data
 *
 * Strictly uses Lucide icon keys (0 emojis!) and realistic starter budgets.
 */

import type { CurrencyCode } from '../core/money';

export interface SeedCategory {
  readonly id: string;
  readonly nameEn: string;
  readonly nameVi: string;
  readonly type: 'expense' | 'income';
  readonly iconKey: string;
  readonly colorToken: string;
  readonly defaultBudgetUsdCents: number;
  readonly defaultBudgetVnd: number;
  readonly sortOrder: number;
}

export const DEFAULT_CATEGORIES: readonly SeedCategory[] = [
  {
    id: 'cat_coffee',
    nameEn: 'Coffee & Drinks',
    nameVi: 'Cà phê & Đồ uống',
    type: 'expense',
    iconKey: 'coffee',
    colorToken: '#B45309',
    defaultBudgetUsdCents: 12000,
    defaultBudgetVnd: 1_200_000,
    sortOrder: 1,
  },
  {
    id: 'cat_dining',
    nameEn: 'Dining',
    nameVi: 'Ăn uống',
    type: 'expense',
    iconKey: 'utensils',
    colorToken: '#C2410C',
    defaultBudgetUsdCents: 45000,
    defaultBudgetVnd: 4_500_000,
    sortOrder: 2,
  },
  {
    id: 'cat_groceries',
    nameEn: 'Groceries',
    nameVi: 'Siêu thị & Thực phẩm',
    type: 'expense',
    iconKey: 'shopping-bag',
    colorToken: '#0F766E',
    defaultBudgetUsdCents: 40000,
    defaultBudgetVnd: 3_500_000,
    sortOrder: 3,
  },
  {
    id: 'cat_transit',
    nameEn: 'Transit & Fuel',
    nameVi: 'Di chuyển & Xăng xe',
    type: 'expense',
    iconKey: 'car',
    colorToken: '#1D4ED8',
    defaultBudgetUsdCents: 20000,
    defaultBudgetVnd: 1_500_000,
    sortOrder: 4,
  },
  {
    id: 'cat_housing',
    nameEn: 'Housing & Utilities',
    nameVi: 'Nhà ở & Điện nước',
    type: 'expense',
    iconKey: 'home',
    colorToken: '#475569',
    defaultBudgetUsdCents: 150000,
    defaultBudgetVnd: 7_500_000,
    sortOrder: 5,
  },
  {
    id: 'cat_bills',
    nameEn: 'Subscriptions',
    nameVi: 'Gói thuê bao',
    type: 'expense',
    iconKey: 'repeat',
    colorToken: '#0F766E',
    defaultBudgetUsdCents: 12000,
    defaultBudgetVnd: 1_000_000,
    sortOrder: 6,
  },
  {
    id: 'cat_health',
    nameEn: 'Health & Fitness',
    nameVi: 'Sức khỏe & Tập luyện',
    type: 'expense',
    iconKey: 'heart-pulse',
    colorToken: '#BE123C',
    defaultBudgetUsdCents: 15000,
    defaultBudgetVnd: 1_200_000,
    sortOrder: 7,
  },
  {
    id: 'cat_shopping',
    nameEn: 'Personal & Gear',
    nameVi: 'Mua sắm cá nhân',
    type: 'expense',
    iconKey: 'credit-card',
    colorToken: '#6D28D9',
    defaultBudgetUsdCents: 25000,
    defaultBudgetVnd: 2_000_000,
    sortOrder: 8,
  },
  {
    id: 'cat_education',
    nameEn: 'Books & Learning',
    nameVi: 'Học tập & Sách',
    type: 'expense',
    iconKey: 'book-open',
    colorToken: '#0369A1',
    defaultBudgetUsdCents: 10000,
    defaultBudgetVnd: 800_000,
    sortOrder: 9,
  },
  {
    id: 'cat_travel',
    nameEn: 'Travel',
    nameVi: 'Du lịch',
    type: 'expense',
    iconKey: 'plane',
    colorToken: '#0E7490',
    defaultBudgetUsdCents: 20000,
    defaultBudgetVnd: 2_000_000,
    sortOrder: 10,
  },
  {
    id: 'cat_salary',
    nameEn: 'Salary',
    nameVi: 'Lương tháng',
    type: 'income',
    iconKey: 'briefcase',
    colorToken: '#15803D',
    defaultBudgetUsdCents: 0,
    defaultBudgetVnd: 0,
    sortOrder: 11,
  },
  {
    id: 'cat_freelance',
    nameEn: 'Freelance & Client',
    nameVi: 'Dự án & Freelance',
    type: 'income',
    iconKey: 'laptop',
    colorToken: '#0F766E',
    defaultBudgetUsdCents: 0,
    defaultBudgetVnd: 0,
    sortOrder: 12,
  },
  {
    id: 'cat_investments',
    nameEn: 'Dividends & Yield',
    nameVi: 'Đầu tư & Cổ tức',
    type: 'income',
    iconKey: 'trending-up',
    colorToken: '#15803D',
    defaultBudgetUsdCents: 0,
    defaultBudgetVnd: 0,
    sortOrder: 13,
  },
  {
    id: 'cat_other_income',
    nameEn: 'Other Income',
    nameVi: 'Thu nhập khác',
    type: 'income',
    iconKey: 'plus-circle',
    colorToken: '#15803D',
    defaultBudgetUsdCents: 0,
    defaultBudgetVnd: 0,
    sortOrder: 14,
  },
];

/**
 * Offline baseline FX rates anchored to USD so multi-currency conversion works
 * immediately on Day 0 even in Airplane Mode before syncing with api.ecosy.pro.
 */
export const BASELINE_USD_FX_RATES: Readonly<Record<CurrencyCode, number>> = {
  USD: 1,
  VND: 25400,
  EUR: 0.92,
  GBP: 0.79,
  JPY: 152,
  SGD: 1.34,
  AUD: 1.53,
  CAD: 1.39,
  KRW: 1390,
};
