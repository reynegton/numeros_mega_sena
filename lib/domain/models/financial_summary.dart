/// Resumo financeiro consolidado das apostas do usuário.
class FinancialSummary {
  const FinancialSummary({
    required this.totalTickets,
    required this.checkedContestsCount,
    required this.pendingContestsCount,
    required this.totalSpent,
    required this.totalWon,
    required this.netBalance,
    required this.roiPercent,
    required this.totalSenas,
    required this.totalQuinas,
    required this.totalQuadras,
    required this.pendingPrizeConfirmations,
  });

  final int totalTickets;
  final int checkedContestsCount;
  final int pendingContestsCount;
  final double totalSpent;
  final double totalWon;
  final double netBalance;

  /// Retorno sobre o investimento em percentual; `null` quando `totalSpent == 0`.
  final double? roiPercent;

  final int totalSenas;
  final int totalQuinas;
  final int totalQuadras;

  /// Quantidade de conferências premiadas em resultados manuais sem rateio oficial.
  final int pendingPrizeConfirmations;
}
