/// S3 — 3-Second Quick-Log Calculator Sheet (STRICT ZERO ADS).
///
/// Built for <3s muscle memory:
/// - `42px Bold tabularFigures` display + live expression preview (`45000 + 15000`)
/// - Auto `000` key for VND/JPY/KRW and `.` key for USD/EUR/GBP/SGD
/// - 1-tap horizontal Lucide vector category strip
/// - Long-press backspace clears full expression
/// - Haptic feedback + double-tap Save guard
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/money.dart';
import '../data/models.dart';
import '../data/spend_repository.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/pressable_scale.dart';

class QuickLogSheet extends StatefulWidget {
  const QuickLogSheet({super.key, required this.controller});

  final SpendController controller;

  static Future<void> show(BuildContext context, SpendController controller) {
    final c = context.ecosy;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(EcosyRadius.sheetTop)),
      ),
      builder: (_) => QuickLogSheet(controller: controller),
    );
  }

  @override
  State<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends State<QuickLogSheet> {
  TxType _type = TxType.expense;
  String _expression = '';
  late String _selectedCategoryId;
  late String _selectedWalletId;
  String? _targetWalletId;
  late DateTime _selectedDate;
  final TextEditingController _noteController = TextEditingController();
  String? _inlineError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final expenseCats = widget.controller.categoriesForType(TxType.expense);
    _selectedCategoryId = expenseCats.isNotEmpty ? expenseCats.first.id : 'cat_food';
    _selectedWalletId = widget.controller.defaultWalletId;
    if (widget.controller.wallets.length > 1) {
      _targetWalletId = widget.controller.wallets[1].id;
    }
    _selectedDate = widget.controller.now;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  CurrencySpec get _currencySpec => SupportedCurrencies.of(widget.controller.currencyCode);

  bool get _hasOperator =>
      _expression.contains('+') ||
      _expression.contains('-') ||
      _expression.contains('×') ||
      _expression.contains('÷');

  ExpressionResult get _previewResult =>
      ExpressionEvaluator.evaluatePreview(_expression, widget.controller.currencyCode);

  void _onTypeChanged(TxType next) {
    setState(() {
      _type = next;
      _inlineError = null;
      if (next == TxType.expense || next == TxType.income) {
        final cats = widget.controller.categoriesForType(next);
        if (cats.isNotEmpty) {
          _selectedCategoryId = cats.first.id;
        }
      }
    });
  }

  void _appendToken(String token) {
    setState(() {
      _inlineError = null;
      const ops = <String>{'+', '-', '×', '÷'};
      if (ops.contains(token)) {
        if (_expression.isEmpty) return;
        final last = _expression[_expression.length - 1];
        if (ops.contains(last)) {
          _expression = '${_expression.substring(0, _expression.length - 1)}$token';
          return;
        }
      }
      if (token == '.') {
        // Prevent duplicate decimal dot in current number segment.
        final parts = _expression.split(RegExp(r'[+\-×÷]'));
        if (parts.isNotEmpty && parts.last.contains('.')) return;
        if (_expression.isEmpty || ops.contains(_expression[_expression.length - 1])) {
          _expression = '${_expression}0.';
          return;
        }
      }
      if (token == '000' && _expression.isEmpty) return;
      if (_expression.length >= 24) return;
      _expression += token;
    });
  }

  void _backspace() {
    if (_expression.isEmpty) return;
    setState(() {
      _inlineError = null;
      _expression = _expression.substring(0, _expression.length - 1);
    });
  }

  void _clearAll() {
    setState(() {
      _inlineError = null;
      _expression = '';
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final s = widget.controller.strings;
    final haptics = widget.controller.settings.hapticsEnabled;

    final result = ExpressionEvaluator.evaluate(
      _expression,
      widget.controller.currencyCode,
      requirePositive: true,
    );

    if (!result.isOk) {
      if (haptics) HapticFeedback.heavyImpact();
      setState(() {
        switch (result.error) {
          case ExpressionErrorType.divisionByZero:
            _inlineError = s.s3ErrDivZero;
          case ExpressionErrorType.empty:
          case ExpressionErrorType.nonPositive:
            _inlineError = s.s3ErrZero;
          default:
            _inlineError = s.s3ErrSyntax;
        }
      });
      return;
    }

    setState(() {
      _saving = true;
      _inlineError = null;
    });

    await widget.controller.addTransaction(
      type: _type,
      amountMinor: result.minorUnits!,
      categoryId: _selectedCategoryId,
      walletId: _selectedWalletId,
      targetWalletId: _type == TxType.transfer ? _targetWalletId : null,
      occurredAt: _selectedDate,
      note: _noteController.text,
    );

    if (haptics) HapticFeedback.mediumImpact();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final s = widget.controller.strings;
    final isVi = s.isVi;
    final haptics = widget.controller.settings.hapticsEnabled;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final preview = _previewResult;
    final displayMinor = preview.isOk ? preview.minorUnits! : 0;
    final Color amountColor;
    if (_expression.isEmpty) {
      amountColor = c.textTertiary;
    } else if (_type == TxType.income) {
      amountColor = c.semanticIncome;
    } else if (_type == TxType.transfer) {
      amountColor = c.accentPrimary;
    } else {
      amountColor = c.textPrimary;
    }

    final categories = _type == TxType.transfer
        ? const <CategoryModel>[]
        : widget.controller.categoriesForType(_type);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: EcosySpacing.s2),
              // Grabber Handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(EcosyRadius.pill),
                ),
              ),
              const SizedBox(height: EcosySpacing.s3),

              // Header: 3-Mode Segmented Pill + Close X (48dp)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: c.bgSurfaceSubtle,
                          borderRadius: BorderRadius.circular(EcosyRadius.pill),
                        ),
                        child: Row(
                          children: <Widget>[
                            _modeTab(c, TxType.expense, s.s3Expense, isVi, haptics),
                            _modeTab(c, TxType.income, s.s3Income, isVi, haptics),
                            _modeTab(c, TxType.transfer, s.s3Transfer, isVi, haptics),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: EcosySpacing.s2),
                    PressableScale(
                      haptic: EcosyHapticKind.selection,
                      hapticsEnabled: haptics,
                      minTouchSize: 48,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.bgSurfaceSubtle,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(EcosyIcons.close, size: 20, color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: EcosySpacing.s4),

              // Hero Amount & Expression Display
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                child: Column(
                  children: <Widget>[
                    SizedBox(
                      height: 20,
                      child: _hasOperator
                          ? Text(
                              _expression,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: EcosyTypography.caption(
                                c,
                                color: c.textTertiary,
                                tabular: true,
                                isVi: isVi,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    SizedBox(
                      height: 52,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          preview.error == ExpressionErrorType.divisionByZero
                              ? s.s3ErrDivZero
                              : MoneyFormatter.format(
                                  displayMinor,
                                  widget.controller.currencyCode,
                                ),
                          style: EcosyTypography.keypadDisplay(
                            c,
                            color: preview.error == ExpressionErrorType.divisionByZero
                                ? c.semanticDanger
                                : amountColor,
                            isVi: isVi,
                          ),
                        ),
                      ),
                    ),
                    if (_inlineError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _inlineError!,
                        style: EcosyTypography.caption(
                          c,
                          color: c.semanticDanger,
                          isVi: isVi,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: EcosySpacing.s3),

              // 1-Tap Horizontal Category Strip (or Target Wallet picker for Transfer)
              SizedBox(
                height: 44,
                child: _type == TxType.transfer
                    ? ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                        itemCount: widget.controller.wallets.length,
                        separatorBuilder: (_, _) => const SizedBox(width: EcosySpacing.s2),
                        itemBuilder: (_, idx) {
                          final w = widget.controller.wallets[idx];
                          final active = _targetWalletId == w.id;
                          return PressableScale(
                            haptic: EcosyHapticKind.selection,
                            hapticsEnabled: haptics,
                            onTap: () => setState(() => _targetWalletId = w.id),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: active ? c.accentPrimarySoft : c.bgSurfaceSubtle,
                                borderRadius: BorderRadius.circular(EcosyRadius.pill),
                                border: Border.all(
                                  color: active ? c.accentPrimary : c.borderHairline,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    EcosyIcons.wallet,
                                    size: 16,
                                    color: active ? c.accentPrimary : c.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${s.s3TargetWallet}: ${w.name}',
                                    style: EcosyTypography.caption(
                                      c,
                                      color: active ? c.accentPrimary : c.textPrimary,
                                      isVi: isVi,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                        itemCount: categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: EcosySpacing.s2),
                        itemBuilder: (_, idx) {
                          final cat = categories[idx];
                          final active = _selectedCategoryId == cat.id;
                          return PressableScale(
                            haptic: EcosyHapticKind.selection,
                            hapticsEnabled: haptics,
                            onTap: () => setState(() => _selectedCategoryId = cat.id),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: active ? c.accentPrimarySoft : c.bgSurfaceSubtle,
                                borderRadius: BorderRadius.circular(EcosyRadius.pill),
                                border: Border.all(
                                  color: active ? c.accentPrimary : c.borderHairline,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    EcosyIcons.fromKey(cat.iconKey),
                                    size: 16,
                                    color: active ? c.accentPrimary : c.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    cat.label(widget.controller.settings.localeCode),
                                    style: EcosyTypography.caption(
                                      c,
                                      color: active ? c.accentPrimary : c.textPrimary,
                                      isVi: isVi,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: EcosySpacing.s3),

              // Compact Metadata & Quick Note Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: EcosySpacing.pageX,
                  vertical: EcosySpacing.s2,
                ),
                decoration: BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: c.borderHairline),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    PressableScale(
                      haptic: EcosyHapticKind.selection,
                      hapticsEnabled: haptics,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: c.bgSurfaceSubtle,
                          borderRadius: BorderRadius.circular(EcosyRadius.tag),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(EcosyIcons.calendar, size: 14, color: c.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              '${_selectedDate.day}/${_selectedDate.month}',
                              style: EcosyTypography.caption(
                                c,
                                color: c.textPrimary,
                                tabular: true,
                                isVi: isVi,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: EcosySpacing.s2),
                    Expanded(
                      child: TextField(
                        controller: _noteController,
                        style: EcosyTypography.bodyMedium(c, isVi: isVi),
                        decoration: InputDecoration(
                          hintText: s.s3NoteHint,
                          hintStyle: EcosyTypography.bodyRegular(
                            c,
                            color: c.textTertiary,
                            isVi: isVi,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Tactile 4-Column Calculator Keypad (ZERO ADS)
              Container(
                color: c.bgCanvas,
                padding: const EdgeInsets.all(EcosySpacing.s3),
                child: Column(
                  children: <Widget>[
                    _keypadRow(c, const <String>['7', '8', '9', '÷'], haptics),
                    const SizedBox(height: EcosySpacing.s2),
                    _keypadRow(c, const <String>['4', '5', '6', '×'], haptics),
                    const SizedBox(height: EcosySpacing.s2),
                    _keypadRow(c, const <String>['1', '2', '3', '-'], haptics),
                    const SizedBox(height: EcosySpacing.s2),
                    _keypadRow(
                      c,
                      <String>[
                        _currencySpec.usesTripleZeroKey ? '000' : '.',
                        '0',
                        'BACK',
                        '+',
                      ],
                      haptics,
                    ),
                    const SizedBox(height: EcosySpacing.s2),
                    Row(
                      children: <Widget>[
                        SizedBox(
                          width: 80,
                          child: PressableScale(
                            haptic: EcosyHapticKind.selection,
                            hapticsEnabled: haptics,
                            onTap: _clearAll,
                            child: Container(
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.bgSurfaceSubtle,
                                borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                                border: Border.all(color: c.borderHairline),
                              ),
                              child: Text(
                                'C',
                                style: EcosyTypography.titleMedium(
                                  c,
                                  color: c.textSecondary,
                                  isVi: isVi,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: EcosySpacing.s2),
                        Expanded(
                          child: PressableScale(
                            enabled: !_saving,
                            haptic: EcosyHapticKind.medium,
                            hapticsEnabled: haptics,
                            onTap: _save,
                            child: Container(
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.accentPrimary,
                                borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                              ),
                              child: _saving
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: c.accentOnPrimary,
                                      ),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          EcosyIcons.check,
                                          size: 20,
                                          color: c.accentOnPrimary,
                                        ),
                                        const SizedBox(width: EcosySpacing.s2),
                                        Text(
                                          s.s3SaveTx,
                                          style: EcosyTypography.sectionTitle(
                                            c,
                                            color: c.accentOnPrimary,
                                            isVi: isVi,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeTab(
    EcosyColors c,
    TxType type,
    String label,
    bool isVi,
    bool haptics,
  ) {
    final active = _type == type;
    return Expanded(
      child: PressableScale(
        haptic: EcosyHapticKind.selection,
        hapticsEnabled: haptics,
        onTap: () => _onTypeChanged(type),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.textPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(EcosyRadius.pill),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EcosyTypography.caption(
              c,
              color: active ? c.textInverse : c.textSecondary,
              isVi: isVi,
            ),
          ),
        ),
      ),
    );
  }

  Widget _keypadRow(EcosyColors c, List<String> keys, bool haptics) {
    return Row(
      children: List<Widget>.generate(keys.length, (i) {
        final key = keys[i];
        final isOp = key == '+' || key == '-' || key == '×' || key == '÷';
        final isBack = key == 'BACK';
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < keys.length - 1 ? EcosySpacing.s2 : 0),
            child: PressableScale(
              haptic: EcosyHapticKind.selection,
              hapticsEnabled: haptics,
              onTap: isBack ? _backspace : () => _appendToken(key),
              onLongPress: isBack ? _clearAll : null,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isOp ? c.bgSurfaceSubtle : c.bgSurface,
                  borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                  border: Border.all(color: c.borderHairline),
                ),
                child: isBack
                    ? Icon(EcosyIcons.deleteKey, size: 20, color: c.textSecondary)
                    : Text(
                        key,
                        style: EcosyTypography.titleMedium(
                          c,
                          color: isOp ? c.accentPrimary : c.textPrimary,
                          tabular: true,
                        ),
                      ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
