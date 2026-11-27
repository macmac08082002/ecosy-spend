/// S1 — 20-Second Value Onboarding (Zero-Login Aha! Moment, 0 Ads).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/bills.dart';
import '../core/i18n.dart';
import '../core/money.dart';
import '../data/spend_repository.dart';
import '../theme/ecosy_theme.dart';
import '../theme/ecosy_tokens.dart';
import '../widgets/ecosy_icons.dart';
import '../widgets/pressable_scale.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final SpendController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late String _localeCode;
  late String _currencyCode;
  late TextEditingController _budgetController;
  final Set<String> _selectedBillIds = <String>{'icloud', 'netflix'};
  String? _budgetError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _localeCode = widget.controller.settings.localeCode;
    _currencyCode = widget.controller.settings.currencyCode;
    final defaultMinor = SupportedCurrencies.of(_currencyCode).defaultMonthlyBudgetMinor;
    _budgetController = TextEditingController(
      text: MoneyFormatter.format(defaultMinor, _currencyCode, showSymbol: false),
    );
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  AppStrings get _s => AppStrings(AppLocale.fromCode(_localeCode));

  List<BillCatalogItem> get _selectedCatalogItems => BillCatalog.onboardingFeatured
      .where((item) => _selectedBillIds.contains(item.id))
      .toList(growable: false);

  int get _annualFixedTotalMinor {
    var sum = 0;
    for (final item in _selectedCatalogItems) {
      final perCycle = item.defaultAmountMinor(_currencyCode);
      sum += item.cycle == BillCycle.yearly ? perCycle : perCycle * 12;
    }
    return sum;
  }

  void _selectCurrency(String code) {
    final spec = SupportedCurrencies.of(code);
    setState(() {
      _currencyCode = spec.code;
      _budgetError = null;
      _budgetController.text = MoneyFormatter.format(
        spec.defaultMonthlyBudgetMinor,
        spec.code,
        showSymbol: false,
      );
    });
  }

  Future<void> _submit({bool skipBills = false}) async {
    if (_submitting) return;
    final parsedBudget = MoneyFormatter.parseMajorInput(_budgetController.text, _currencyCode);
    if (!skipBills && (parsedBudget == null || parsedBudget <= 0)) {
      HapticFeedback.heavyImpact();
      setState(() => _budgetError = _s.s1BudgetError);
      return;
    }

    setState(() {
      _budgetError = null;
      _submitting = true;
    });

    final fallbackBudget = SupportedCurrencies.of(_currencyCode).defaultMonthlyBudgetMinor;
    await widget.controller.completeOnboarding(
      localeCode: _localeCode,
      currencyCode: _currencyCode,
      monthlyBudgetMinor: (parsedBudget != null && parsedBudget > 0) ? parsedBudget : fallbackBudget,
      selectedCatalogBills: skipBills ? const <BillCatalogItem>[] : _selectedCatalogItems,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ecosy;
    final isVi = _s.isVi;
    final spec = SupportedCurrencies.of(_currencyCode);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Utility Row (Language Pill + Skip)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: EcosySpacing.pageX,
                vertical: EcosySpacing.s2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  PressableScale(
                    haptic: EcosyHapticKind.selection,
                    minTouchSize: EcosySpacing.minTouchAndroid,
                    onTap: () {
                      setState(() {
                        _localeCode = _localeCode == 'vi' ? 'en' : 'vi';
                      });
                    },
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        borderRadius: BorderRadius.circular(EcosyRadius.pill),
                        border: Border.all(color: c.borderHairline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(EcosyIcons.globe, size: 16, color: c.accentPrimary),
                          const SizedBox(width: EcosySpacing.s2),
                          Text(
                            isVi ? 'Tiếng Việt' : 'English',
                            style: EcosyTypography.caption(c, color: c.textPrimary, isVi: isVi),
                          ),
                        ],
                      ),
                    ),
                  ),
                  PressableScale(
                    haptic: EcosyHapticKind.selection,
                    minTouchSize: EcosySpacing.minTouchAndroid,
                    onTap: () => _submit(skipBills: true),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      child: Text(
                        _s.skip,
                        style: EcosyTypography.bodyMedium(c, color: c.textSecondary, isVi: isVi),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Onboarding Form
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: EcosySpacing.pageX),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SizedBox(height: EcosySpacing.s2),
                    Text(
                      _s.brandTag,
                      style: EcosyTypography.microLabel(c, color: c.accentPrimary, isVi: isVi),
                    ),
                    const SizedBox(height: EcosySpacing.s2),
                    Text(
                      _s.s1Title,
                      style: EcosyTypography.screenTitle(c, isVi: isVi),
                    ),
                    const SizedBox(height: EcosySpacing.s2),
                    Text(
                      _s.s1Subtitle,
                      style: EcosyTypography.bodyRegular(c, isVi: isVi),
                    ),

                    const SizedBox(height: EcosySpacing.s6),

                    // Step 1: Primary Currency
                    Text(
                      _s.s1StepCurrency,
                      style: EcosyTypography.sectionTitle(c, isVi: isVi),
                    ),
                    const SizedBox(height: EcosySpacing.s3),
                    Wrap(
                      spacing: EcosySpacing.s2,
                      runSpacing: EcosySpacing.s2,
                      children: SupportedCurrencies.all.take(6).map((cur) {
                        final active = cur.code == _currencyCode;
                        return PressableScale(
                          haptic: EcosyHapticKind.selection,
                          minTouchSize: 44,
                          onTap: () => _selectCurrency(cur.code),
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: active ? c.accentPrimary : c.bgSurface,
                              borderRadius: BorderRadius.circular(EcosyRadius.pill),
                              border: Border.all(
                                color: active ? c.accentPrimary : c.borderHairline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '${cur.code} ${cur.symbol}',
                                  style: EcosyTypography.bodyMedium(
                                    c,
                                    color: active ? c.accentOnPrimary : c.textPrimary,
                                    tabular: true,
                                    isVi: isVi,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),

                    const SizedBox(height: EcosySpacing.s6),

                    // Step 2: Monthly Target Budget
                    Text(
                      _s.s1StepBudget,
                      style: EcosyTypography.sectionTitle(c, isVi: isVi),
                    ),
                    const SizedBox(height: EcosySpacing.s3),
                    Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                        border: Border.all(
                          color: _budgetError != null ? c.semanticDanger : c.borderStrong,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: c.bgSurfaceSubtle,
                              borderRadius: BorderRadius.circular(EcosyRadius.tag),
                            ),
                            child: Text(
                              spec.code,
                              style: EcosyTypography.caption(
                                c,
                                color: c.textSecondary,
                                tabular: true,
                                isVi: isVi,
                              ),
                            ),
                          ),
                          const SizedBox(width: EcosySpacing.s3),
                          Expanded(
                            child: TextField(
                              controller: _budgetController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: EcosyTypography.titleMedium(
                                c,
                                tabular: true,
                                isVi: isVi,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (_) {
                                if (_budgetError != null) {
                                  setState(() => _budgetError = null);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_budgetError != null) ...[
                      const SizedBox(height: EcosySpacing.s2),
                      Text(
                        _budgetError!,
                        style: EcosyTypography.caption(
                          c,
                          color: c.semanticDanger,
                          isVi: isVi,
                        ),
                      ),
                    ],

                    const SizedBox(height: EcosySpacing.s6),

                    // Step 3: Quick-Pick Recurring Bills
                    Text(
                      _s.s1StepBills,
                      style: EcosyTypography.sectionTitle(c, isVi: isVi),
                    ),
                    const SizedBox(height: EcosySpacing.s3),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: BillCatalog.onboardingFeatured.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: EcosySpacing.s3,
                        crossAxisSpacing: EcosySpacing.s3,
                        childAspectRatio: 2.25,
                      ),
                      itemBuilder: (context, index) {
                        final item = BillCatalog.onboardingFeatured[index];
                        final selected = _selectedBillIds.contains(item.id);
                        return PressableScale(
                          haptic: EcosyHapticKind.selection,
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedBillIds.remove(item.id);
                              } else {
                                _selectedBillIds.add(item.id);
                              }
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: selected ? c.accentPrimarySoft : c.bgSurface,
                              borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                              border: Border.all(
                                color: selected ? c.accentPrimary : c.borderHairline,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  EcosyIcons.fromKey(item.iconKey),
                                  size: 18,
                                  color: selected ? c.accentPrimary : c.textSecondary,
                                ),
                                const SizedBox(width: EcosySpacing.s2),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        item.label(_localeCode),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: EcosyTypography.caption(
                                          c,
                                          color: c.textPrimary,
                                          isVi: isVi,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        MoneyFormatter.format(
                                          item.defaultAmountMinor(_currencyCode),
                                          _currencyCode,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: EcosyTypography.microLabel(
                                          c,
                                          color: selected ? c.accentPrimary : c.textTertiary,
                                          tabular: true,
                                          isVi: isVi,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  Icon(EcosyIcons.check, size: 16, color: c.accentPrimary),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: EcosySpacing.s5),

                    // Instant Aha! Card — Annual Fixed Spend
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(EcosySpacing.cardPad),
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        borderRadius: BorderRadius.circular(EcosyRadius.cardLg),
                        border: Border.all(color: c.borderHairline),
                        boxShadow: c.elevationMd,
                      ),
                      child: _selectedBillIds.isEmpty
                          ? Text(
                              _s.s1AhaEmpty,
                              style: EcosyTypography.bodyRegular(c, isVi: isVi),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  _s.s1AhaLabel,
                                  style: EcosyTypography.microLabel(c, isVi: isVi),
                                ),
                                const SizedBox(height: EcosySpacing.s2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    MoneyFormatter.format(_annualFixedTotalMinor, _currencyCode),
                                    style: EcosyTypography.displayHero(
                                      c,
                                      color: c.semanticExpense,
                                      isVi: isVi,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: EcosySpacing.s2),
                                Row(
                                  children: <Widget>[
                                    Icon(EcosyIcons.bellRing, size: 16, color: c.accentPrimary),
                                    const SizedBox(width: EcosySpacing.s2),
                                    Expanded(
                                      child: Text(
                                        _s.s1AhaReminder,
                                        style: EcosyTypography.caption(
                                          c,
                                          color: c.textSecondary,
                                          isVi: isVi,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: EcosySpacing.s6),
                  ],
                ),
              ),
            ),

            // Sticky SafeArea Primary CTA
            Container(
              padding: const EdgeInsets.fromLTRB(
                EcosySpacing.pageX,
                EcosySpacing.s3,
                EcosySpacing.pageX,
                EcosySpacing.s4,
              ),
              decoration: BoxDecoration(
                color: c.bgCanvas,
                border: Border(top: BorderSide(color: c.borderHairline)),
              ),
              child: PressableScale(
                enabled: !_submitting,
                haptic: EcosyHapticKind.medium,
                onTap: () => _submit(skipBills: false),
                child: Container(
                  width: double.infinity,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.accentPrimary,
                    borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
                  ),
                  child: _submitting
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.accentOnPrimary,
                          ),
                        )
                      : Text(
                          _s.s1Cta,
                          style: EcosyTypography.sectionTitle(
                            c,
                            color: c.accentOnPrimary,
                            isVi: isVi,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
