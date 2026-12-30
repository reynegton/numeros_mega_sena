import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../../domain/models/ticket.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';

/// Controlador dos campos de concurso, teimosinha, bolão e valor pago do bilhete.
class TicketBolaoController extends ChangeNotifier {
  TicketBolaoController({
    Ticket? existingTicket,
    required int suggestedNextContest,
    required double initialTheoreticalCost,
  }) : startContestController = TextEditingController(
         text: (existingTicket?.startContest ?? suggestedNextContest)
             .toString(),
       ),
       contestCountController = TextEditingController(
         text: (existingTicket?.contestCount ?? 1).toString(),
       ),
       totalSharesController = TextEditingController(
         text: (existingTicket?.totalShares ?? 2).toString(),
       ),
       mySharesController = TextEditingController(
         text: (existingTicket?.myShares ?? 1).toString(),
       ),
       isBolao = existingTicket?.isBolao ?? false,
       amountPaidManuallyEdited = existingTicket != null,
       amountPaidController = TextEditingController(
         text: formatEditableAmount(
           existingTicket?.amountPaid ?? initialTheoreticalCost,
         ),
       );

  final TextEditingController startContestController;
  final TextEditingController contestCountController;
  final TextEditingController totalSharesController;
  final TextEditingController mySharesController;
  final TextEditingController amountPaidController;

  bool isBolao;
  bool amountPaidManuallyEdited;

  int get parsedContestCount {
    final parsed = int.tryParse(contestCountController.text.trim());
    if (parsed == null || parsed < 1) return 1;
    return parsed;
  }

  int get startContest => int.parse(startContestController.text.trim());
  int get contestCount => int.parse(contestCountController.text.trim());
  int get totalShares =>
      isBolao ? int.parse(totalSharesController.text.trim()) : 1;
  int get myShares => isBolao ? int.parse(mySharesController.text.trim()) : 1;
  double get amountPaid => parseAmount(amountPaidController.text) ?? 0.0;

  /// Formata um valor monetário para edição com vírgula decimal.
  static String formatEditableAmount(double value) {
    return value.toStringAsFixed(2).replaceAll('.', ',');
  }

  /// Faz o parsing de um valor monetário digitado pelo usuário.
  static double? parseAmount(String raw) {
    final normalized = raw.trim().replaceAll('R\$', '').replaceAll(' ', '');
    if (normalized.isEmpty) return null;

    String numeric;
    if (normalized.contains(',') && normalized.contains('.')) {
      numeric = normalized.replaceAll('.', '').replaceAll(',', '.');
    } else if (normalized.contains(',')) {
      numeric = normalized.replaceAll(',', '.');
    } else {
      numeric = normalized;
    }

    final parsed = double.tryParse(numeric);
    if (parsed == null || parsed.isNaN || !parsed.isFinite) return null;
    return parsed;
  }

  void syncTheoreticalCost(double theoreticalCost) {
    if (amountPaidManuallyEdited) return;
    amountPaidController.text = formatEditableAmount(theoreticalCost);
  }

  void onContestCountChanged(double theoreticalCost) {
    syncTheoreticalCost(theoreticalCost);
    notifyListeners();
  }

  void applyTeimosinhaPreset(
    int count,
    double Function() computeTheoreticalCost,
  ) {
    contestCountController.text = count.toString();
    syncTheoreticalCost(computeTheoreticalCost());
    notifyListeners();
  }

  void setBolao(bool value) {
    isBolao = value;
    notifyListeners();
  }

  void markAmountManuallyEdited() {
    if (amountPaidManuallyEdited) return;
    amountPaidManuallyEdited = true;
    notifyListeners();
  }

  void resetAmountToTheoretical(double theoreticalCost) {
    amountPaidManuallyEdited = false;
    syncTheoreticalCost(theoreticalCost);
    notifyListeners();
  }

  @override
  void dispose() {
    startContestController.dispose();
    contestCountController.dispose();
    totalSharesController.dispose();
    mySharesController.dispose();
    amountPaidController.dispose();
    super.dispose();
  }
}

/// Seção do formulário de bilhete com concurso, teimosinha, bolão/cotas e valor pago.
class TicketBolaoSection extends StatelessWidget {
  const TicketBolaoSection({
    super.key,
    required this.controller,
    required this.computeTheoreticalCost,
    this.gameType = LotteryGameType.megaSena,
  });

  final TicketBolaoController controller;
  final double Function() computeTheoreticalCost;
  final LotteryGameType gameType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    const tabularStyle = TextStyle(
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final parsedContestCount = controller.parsedContestCount;
        final isBolao = controller.isBolao;
        final theoreticalCost = computeTheoreticalCost();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controller.startContestController,
                    keyboardType: TextInputType.number,
                    style: tabularStyle,
                    decoration: InputDecoration(
                      fillColor: colors.card,
                      labelText: 'Concurso inicial',
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 1) {
                        return 'Informe um concurso >= 1.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: controller.contestCountController,
                    keyboardType: TextInputType.number,
                    style: tabularStyle,
                    decoration: InputDecoration(
                      fillColor: colors.card,
                      labelText: 'Qtd. concursos',
                    ),
                    onChanged: (_) =>
                        controller.onContestCountChanged(computeTheoreticalCost()),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 1) {
                        return 'Informe >= 1.';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Teimosinha',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs + 2,
              children: [
                ChoiceChip(
                  label: const Text('1 (Avulso)'),
                  selected: parsedContestCount == 1,
                  onSelected: (_) => controller.applyTeimosinhaPreset(
                    1,
                    computeTheoreticalCost,
                  ),
                ),
                for (final preset in gameType.spec.teimosinhaPresets)
                  ChoiceChip(
                    label: Text('$preset'),
                    selected: parsedContestCount == preset,
                    onSelected: (_) => controller.applyTeimosinhaPreset(
                      preset,
                      computeTheoreticalCost,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Material(
              color: colors.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    title: Text(
                      'Bolão',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Dividir prêmio proporcionalmente às suas cotas',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    value: isBolao,
                    onChanged: controller.setBolao,
                  ),
                  if (isBolao) ...[
                    Divider(height: AppSpacing.md, color: colors.border),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: controller.totalSharesController,
                              keyboardType: TextInputType.number,
                              style: tabularStyle,
                              decoration: const InputDecoration(
                                labelText: 'Total de cotas',
                              ),
                              validator: (value) {
                                if (!isBolao) return null;
                                final parsed =
                                    int.tryParse(value?.trim() ?? '');
                                if (parsed == null || parsed < 1) {
                                  return 'Informe >= 1.';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: controller.mySharesController,
                              keyboardType: TextInputType.number,
                              style: tabularStyle,
                              decoration: const InputDecoration(
                                labelText: 'Minhas cotas',
                              ),
                              validator: (value) {
                                if (!isBolao) return null;
                                final myShares =
                                    int.tryParse(value?.trim() ?? '');
                                final totalShares = int.tryParse(
                                  controller.totalSharesController.text.trim(),
                                );
                                if (myShares == null || myShares < 1) {
                                  return 'Informe >= 1.';
                                }
                                if (totalShares != null &&
                                    myShares > totalShares) {
                                  return 'Máx. $totalShares.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: controller.amountPaidController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: tabularStyle,
              decoration: InputDecoration(
                fillColor: colors.card,
                labelText: 'Valor pago (R\$)',
                helperText:
                    'Custo teórico: ${BrlFormatter.formatCurrency(theoreticalCost)}',
                helperStyle: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                suffixIcon: controller.amountPaidManuallyEdited
                    ? TextButton(
                        onPressed: () => controller.resetAmountToTheoretical(
                          computeTheoreticalCost(),
                        ),
                        child: const Text('Usar teórico'),
                      )
                    : null,
              ),
              onChanged: (_) => controller.markAmountManuallyEdited(),
              validator: (value) {
                final parsed = TicketBolaoController.parseAmount(value ?? '');
                if (parsed == null || parsed < 0) {
                  return 'Informe um valor válido (>= 0).';
                }
                return null;
              },
            ),
          ],
        );
      },
    );
  }
}
