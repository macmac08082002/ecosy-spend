/**
 * S3 — 3-Second Quick-Log Calculator Sheet (Modal)
 *
 * Hard Studio Rule: ZERO ADS on this screen!
 * Built for sub-3-second entry: exact rational expression keypad (45000 + 15000, 12.50 * 2),
 * haptic taps, 1-tap Lucide category strip, VND/JPY '000' shortcut key, 52pt touch targets.
 */

import React, { useMemo, useState } from 'react';
import {
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import {
  Calendar,
  Camera,
  Check,
  Delete,
  Wallet as WalletIcon,
  X,
} from 'lucide-react-native';
import { CategoryIcon } from '../src/components/CategoryIcon';
import { formatCalendarDate } from '../src/core/bills';
import {
  evaluateMoneyExpression,
  formatMoney,
  getCurrencyMeta,
} from '../src/core/money';
import type { TransactionType } from '../src/db/repository';
import { useAppStore } from '../src/state/AppStoreContext';
import {
  ICON_STROKE_WIDTH,
  MIN_TOUCH_TARGET,
  RADIUS,
  SPACING,
  TABULAR_NUMS_STYLE,
  TYPOGRAPHY,
} from '../src/theme/tokens';

const OPERATORS = new Set(['+', '-', '×', '÷']);

export default function QuickLogSheet() {
  const router = useRouter();
  const {
    palette,
    locale,
    wallets,
    categories,
    activeWalletId,
    baseCurrency,
    fxLookup,
    addTransaction,
    triggerHaptic,
    t,
  } = useAppStore();

  const [txType, setTxType] = useState<TransactionType>('expense');
  const [expression, setExpression] = useState<string>('');
  const [selectedWalletId, setSelectedWalletId] = useState<string>(
    activeWalletId ?? wallets[0]?.id ?? 'wallet_main',
  );
  const [targetWalletId, setTargetWalletId] = useState<string>(
    wallets[1]?.id ?? wallets[0]?.id ?? 'wallet_main',
  );
  const [selectedCategoryId, setSelectedCategoryId] = useState<string>('cat_coffee');
  const [note, setNote] = useState<string>('');
  const [receiptAttached, setReceiptAttached] = useState<boolean>(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [saving, setSaving] = useState<boolean>(false);

  const selectedWallet =
    wallets.find((w) => w.id === selectedWalletId) ?? wallets[0] ?? null;
  const activeCurrency = selectedWallet?.currencyCode ?? baseCurrency;
  const currencyMeta = getCurrencyMeta(activeCurrency);

  const filteredCategories = useMemo(
    () =>
      categories.filter((c) =>
        txType === 'income' ? c.type === 'income' : c.type === 'expense',
      ),
    [categories, txType],
  );

  const evalResult = useMemo(
    () =>
      evaluateMoneyExpression(expression, activeCurrency, {
        allowTrailingOperator: true,
      }),
    [activeCurrency, expression],
  );

  const displayAmount = useMemo(() => {
    if (!expression) return formatMoney(0, activeCurrency);
    if (evalResult.ok) return formatMoney(evalResult.amountMinor, activeCurrency);
    if (evalResult.error === 'DIV_BY_ZERO') return t('quickLog.divByZero');
    return formatMoney(0, activeCurrency);
  }, [activeCurrency, evalResult, expression, t]);

  const handleTypeSwitch = (next: TransactionType) => {
    triggerHaptic('light');
    setTxType(next);
    setErrorMsg(null);
    if (next === 'income') {
      const firstInc = categories.find((c) => c.type === 'income');
      if (firstInc) setSelectedCategoryId(firstInc.id);
    } else if (next === 'expense') {
      const firstExp = categories.find((c) => c.type === 'expense');
      if (firstExp) setSelectedCategoryId(firstExp.id);
    }
  };

  const appendKey = (key: string) => {
    triggerHaptic('light');
    setErrorMsg(null);
    setExpression((prev) => {
      if (prev.length >= 28) return prev;
      if (OPERATORS.has(key)) {
        if (!prev) return prev;
        const trimmed = prev.trimEnd();
        const lastChar = trimmed[trimmed.length - 1] ?? '';
        if (OPERATORS.has(lastChar)) {
          return `${trimmed.slice(0, -1)}${key} `;
        }
        return `${trimmed} ${key} `;
      }
      if (key === '.') {
        const parts = prev.split(/[+\-×÷]/);
        const currentOperand = (parts[parts.length - 1] ?? '').trim();
        if (currentOperand.includes('.')) return prev;
        return currentOperand.length === 0 ? `${prev}0.` : `${prev}.`;
      }
      if (key === '000' && (!prev || prev.trim().endsWith('+') || prev.trim().endsWith('-'))) {
        return prev;
      }
      return `${prev}${key}`;
    });
  };

  const handleBackspace = () => {
    triggerHaptic('light');
    setErrorMsg(null);
    setExpression((prev) => prev.trimEnd().slice(0, -1).trimEnd());
  };

  const handleClear = () => {
    triggerHaptic('light');
    setErrorMsg(null);
    setExpression('');
  };

  const cycleWallet = () => {
    if (wallets.length <= 1) return;
    triggerHaptic('light');
    const idx = wallets.findIndex((w) => w.id === selectedWalletId);
    const next = wallets[(idx + 1) % wallets.length];
    if (next) setSelectedWalletId(next.id);
  };

  const handleSave = async () => {
    if (saving) return;
    const strictEval = evaluateMoneyExpression(expression, activeCurrency, {
      allowTrailingOperator: true,
    });
    if (!strictEval.ok) {
      setErrorMsg(
        strictEval.error === 'DIV_BY_ZERO'
          ? t('quickLog.divByZero')
          : t('quickLog.invalidAmount'),
      );
      return;
    }
    if (strictEval.amountMinor <= 0) {
      setErrorMsg(t('quickLog.invalidAmount'));
      return;
    }

    setSaving(true);
    try {
      const fxRate = fxLookup.getRate(activeCurrency, baseCurrency);
      await addTransaction({
        walletId: selectedWalletId,
        categoryId: txType === 'transfer' ? null : selectedCategoryId,
        type: txType,
        amountMinor: strictEval.amountMinor,
        currencyCode: activeCurrency,
        fxRateToBase: fxRate,
        note,
        receiptLocalUri: receiptAttached ? 'local://receipt-attached' : null,
        localDate: formatCalendarDate(new Date()),
        targetWalletId: txType === 'transfer' ? targetWalletId : null,
      });
      router.back();
    } finally {
      setSaving(false);
    }
  };

  const decimalOrTripleZeroKey = currencyMeta.decimals === 0 ? '000' : '.';
  const keypadRows: readonly (readonly string[])[] = [
    ['7', '8', '9', '÷'],
    ['4', '5', '6', '×'],
    ['1', '2', '3', '-'],
    [decimalOrTripleZeroKey, '0', 'BACKSPACE', '+'],
  ];

  return (
    <SafeAreaView style={[styles.safe, { backgroundColor: palette.bg.surface }]}>
      {/* Top Bar: Segmented Type Pill + Close Button */}
      <View style={styles.topHeader}>
        <View
          style={[
            styles.segmentBar,
            { backgroundColor: palette.bg.surfaceSubtle, borderColor: palette.border.hairline },
          ]}
        >
          {(['expense', 'income', 'transfer'] as const).map((typeOpt) => {
            const active = txType === typeOpt;
            return (
              <TouchableOpacity
                key={typeOpt}
                onPress={() => handleTypeSwitch(typeOpt)}
                accessibilityRole="button"
                style={[
                  styles.segmentItem,
                  active && { backgroundColor: palette.text.primary },
                ]}
              >
                <Text
                  style={[
                    styles.segmentLabel,
                    { color: active ? palette.text.inverse : palette.text.secondary },
                  ]}
                >
                  {t(`quickLog.${typeOpt}`)}
                </Text>
              </TouchableOpacity>
            );
          })}
        </View>

        <TouchableOpacity
          onPress={() => router.back()}
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          style={[styles.closeBtn, { backgroundColor: palette.bg.surfaceSubtle }]}
        >
          <X size={18} color={palette.text.primary} strokeWidth={ICON_STROKE_WIDTH} />
        </TouchableOpacity>
      </View>

      {/* Live Formula & Tabular Currency Amount Display */}
      <View style={styles.displayArea}>
        <Text
          numberOfLines={1}
          style={[styles.formulaPreview, TABULAR_NUMS_STYLE, { color: palette.text.tertiary }]}
        >
          {evalResult.ok && evalResult.hasOperator ? expression : activeCurrency}
        </Text>
        <Text
          numberOfLines={1}
          adjustsFontSizeToFit
          style={[
            styles.amountDisplay,
            TABULAR_NUMS_STYLE,
            {
              color:
                txType === 'income'
                  ? palette.semantic.income
                  : txType === 'expense'
                    ? palette.text.primary
                    : palette.accent.primary,
            },
          ]}
        >
          {displayAmount}
        </Text>
        {errorMsg ? (
          <Text style={[styles.errorText, { color: palette.semantic.danger }]}>{errorMsg}</Text>
        ) : null}
      </View>

      {/* Horizontal 1-Tap Category Strip (Lucide Icons Only) */}
      {txType !== 'transfer' ? (
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={styles.categoryStrip}
          style={styles.categoryScroll}
        >
          {filteredCategories.map((cat) => {
            const active = cat.id === selectedCategoryId;
            return (
              <TouchableOpacity
                key={cat.id}
                onPress={() => {
                  triggerHaptic('light');
                  setSelectedCategoryId(cat.id);
                }}
                accessibilityRole="button"
                style={[
                  styles.categoryPill,
                  {
                    backgroundColor: active ? palette.accent.primarySoft : palette.bg.surfaceSubtle,
                    borderColor: active ? palette.accent.primary : palette.border.hairline,
                  },
                ]}
              >
                <CategoryIcon
                  iconKey={cat.iconKey}
                  size={15}
                  color={active ? palette.accent.primary : palette.text.secondary}
                />
                <Text
                  style={[
                    styles.categoryPillText,
                    { color: active ? palette.accent.primary : palette.text.primary },
                  ]}
                >
                  {locale === 'vi' ? cat.nameVi : cat.nameEn}
                </Text>
              </TouchableOpacity>
            );
          })}
        </ScrollView>
      ) : (
        <View style={styles.transferWalletRow}>
          <Text style={[TYPOGRAPHY.caption, { color: palette.text.secondary }]}>
            {t('quickLog.selectToWallet')}:
          </Text>
          {wallets.map((w) => {
            const active = w.id === targetWalletId;
            return (
              <TouchableOpacity
                key={w.id}
                onPress={() => setTargetWalletId(w.id)}
                style={[
                  styles.miniChip,
                  {
                    backgroundColor: active ? palette.accent.primarySoft : palette.bg.surfaceSubtle,
                    borderColor: active ? palette.accent.primary : palette.border.hairline,
                  },
                ]}
              >
                <Text
                  style={[
                    styles.miniChipText,
                    { color: active ? palette.accent.primary : palette.text.primary },
                  ]}
                >
                  {w.name}
                </Text>
              </TouchableOpacity>
            );
          })}
        </View>
      )}

      {/* Compact Single-Line Metadata Bar (Date, Wallet, Note, Receipt) */}
      <View
        style={[
          styles.metaBar,
          {
            borderTopColor: palette.border.hairline,
            borderBottomColor: palette.border.hairline,
          },
        ]}
      >
        <View style={styles.metaChipsRow}>
          <View
            style={[
              styles.miniChip,
              { backgroundColor: palette.bg.surfaceSubtle, borderColor: palette.border.hairline },
            ]}
          >
            <Calendar size={12} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
            <Text style={[styles.miniChipText, { color: palette.text.primary }]}>
              {t('common.today')}
            </Text>
          </View>

          <TouchableOpacity
            onPress={cycleWallet}
            accessibilityRole="button"
            style={[
              styles.miniChip,
              { backgroundColor: palette.bg.surfaceSubtle, borderColor: palette.border.hairline },
            ]}
          >
            <WalletIcon size={12} color={palette.accent.primary} strokeWidth={ICON_STROKE_WIDTH} />
            <Text style={[styles.miniChipText, { color: palette.text.primary }]}>
              {selectedWallet?.name ?? 'Main'} · {activeCurrency}
            </Text>
          </TouchableOpacity>

          <TouchableOpacity
            onPress={() => {
              triggerHaptic('light');
              setReceiptAttached((v) => !v);
            }}
            accessibilityRole="button"
            style={[
              styles.miniChip,
              {
                backgroundColor: receiptAttached
                  ? palette.accent.primarySoft
                  : palette.bg.surfaceSubtle,
                borderColor: receiptAttached ? palette.accent.primary : palette.border.hairline,
              },
            ]}
          >
            {receiptAttached ? (
              <Check size={12} color={palette.accent.primary} strokeWidth={2} />
            ) : (
              <Camera size={12} color={palette.text.secondary} strokeWidth={ICON_STROKE_WIDTH} />
            )}
            <Text
              style={[
                styles.miniChipText,
                { color: receiptAttached ? palette.accent.primary : palette.text.primary },
              ]}
            >
              {receiptAttached ? t('quickLog.receiptAttached') : t('quickLog.attachReceipt')}
            </Text>
          </TouchableOpacity>
        </View>

        <TextInput
          value={note}
          onChangeText={setNote}
          placeholder={t('quickLog.notePlaceholder')}
          placeholderTextColor={palette.text.tertiary}
          style={[styles.noteInput, { color: palette.text.primary }]}
          returnKeyType="done"
        />
      </View>

      {/* Tactile 4-Column Custom Calculator Keypad (ZERO Ads, 52pt Keys) */}
      <View style={[styles.keypadContainer, { backgroundColor: palette.bg.canvas }]}>
        {keypadRows.map((row, rowIdx) => (
          <View key={rowIdx} style={styles.keypadRow}>
            {row.map((key) => {
              const isOp = OPERATORS.has(key);
              const isBack = key === 'BACKSPACE';
              return (
                <TouchableOpacity
                  key={key}
                  onPress={() => (isBack ? handleBackspace() : appendKey(key))}
                  onLongPress={isBack ? handleClear : undefined}
                  accessibilityRole="button"
                  style={[
                    styles.keypadKey,
                    {
                      backgroundColor: isOp ? palette.bg.surfaceSubtle : palette.bg.surface,
                      borderColor: palette.border.hairline,
                    },
                  ]}
                >
                  {isBack ? (
                    <Delete
                      size={20}
                      color={palette.text.secondary}
                      strokeWidth={ICON_STROKE_WIDTH}
                    />
                  ) : (
                    <Text
                      style={[
                        styles.keypadKeyText,
                        TABULAR_NUMS_STYLE,
                        {
                          color: isOp ? palette.accent.primary : palette.text.primary,
                          fontSize: key === '000' ? 16 : 21,
                        },
                      ]}
                    >
                      {key}
                    </Text>
                  )}
                </TouchableOpacity>
              );
            })}
          </View>
        ))}

        {/* Bottom Action Row: Clear + Prominent Save CTA */}
        <View style={styles.keypadActionRow}>
          <TouchableOpacity
            onPress={handleClear}
            accessibilityRole="button"
            style={[
              styles.clearKey,
              { backgroundColor: palette.bg.surface, borderColor: palette.border.hairline },
            ]}
          >
            <Text style={[styles.clearKeyText, { color: palette.text.secondary }]}>C</Text>
          </TouchableOpacity>

          <TouchableOpacity
            onPress={() => void handleSave()}
            disabled={saving}
            accessibilityRole="button"
            style={[styles.saveCta, { backgroundColor: palette.accent.primary }]}
          >
            <Check size={20} color={palette.accent.onPrimary} strokeWidth={2.2} />
            <Text style={[styles.saveCtaText, { color: palette.accent.onPrimary }]}>
              {t('common.save')}
            </Text>
          </TouchableOpacity>
        </View>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: {
    flex: 1,
  },
  topHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: SPACING.pageX,
    paddingTop: SPACING.md,
    gap: SPACING.md,
  },
  segmentBar: {
    flex: 1,
    flexDirection: 'row',
    borderRadius: RADIUS.pill,
    borderWidth: 1,
    padding: 3,
  },
  segmentItem: {
    flex: 1,
    minHeight: 36,
    borderRadius: RADIUS.pill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  segmentLabel: {
    fontSize: 13,
    fontWeight: '600',
  },
  closeBtn: {
    width: MIN_TOUCH_TARGET,
    height: MIN_TOUCH_TARGET,
    borderRadius: MIN_TOUCH_TARGET / 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  displayArea: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: SPACING.pageX,
    minHeight: 108,
  },
  formulaPreview: {
    fontSize: 14,
    fontWeight: '500',
    marginBottom: 4,
  },
  amountDisplay: {
    fontSize: 42,
    lineHeight: 48,
    fontWeight: '700',
    letterSpacing: -1,
  },
  errorText: {
    fontSize: 12,
    fontWeight: '600',
    marginTop: 6,
  },
  categoryScroll: {
    flexGrow: 0,
    marginBottom: SPACING.md,
  },
  categoryStrip: {
    paddingHorizontal: SPACING.pageX,
    gap: SPACING.sm,
  },
  categoryPill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 14,
    minHeight: 38,
    borderRadius: RADIUS.pill,
    borderWidth: 1,
  },
  categoryPillText: {
    fontSize: 13,
    fontWeight: '600',
  },
  transferWalletRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: SPACING.sm,
    paddingHorizontal: SPACING.pageX,
    marginBottom: SPACING.md,
  },
  metaBar: {
    borderTopWidth: StyleSheet.hairlineWidth,
    borderBottomWidth: StyleSheet.hairlineWidth,
    paddingHorizontal: SPACING.pageX,
    paddingVertical: SPACING.sm,
    gap: SPACING.sm,
  },
  metaChipsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    flexWrap: 'wrap',
    gap: SPACING.sm,
  },
  miniChip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 5,
    borderWidth: 1,
    borderRadius: RADIUS.pill,
    paddingHorizontal: 10,
    height: 30,
  },
  miniChipText: {
    fontSize: 12,
    fontWeight: '600',
  },
  noteInput: {
    fontSize: 14,
    height: 36,
    paddingVertical: 0,
  },
  keypadContainer: {
    paddingHorizontal: SPACING.md,
    paddingTop: SPACING.md,
    paddingBottom: SPACING.md,
    gap: SPACING.sm,
  },
  keypadRow: {
    flexDirection: 'row',
    gap: SPACING.sm,
  },
  keypadKey: {
    flex: 1,
    height: 52,
    borderRadius: RADIUS.cardSm,
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  keypadKeyText: {
    fontWeight: '600',
  },
  keypadActionRow: {
    flexDirection: 'row',
    gap: SPACING.sm,
    marginTop: 2,
  },
  clearKey: {
    width: 78,
    height: 52,
    borderRadius: RADIUS.cardSm,
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  clearKeyText: {
    fontSize: 17,
    fontWeight: '700',
  },
  saveCta: {
    flex: 1,
    height: 52,
    borderRadius: RADIUS.cardSm,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: SPACING.sm,
  },
  saveCtaText: {
    fontSize: 16,
    fontWeight: '700',
  },
});
