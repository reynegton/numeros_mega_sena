import 'draw_result.dart';

/// Resultado da sincronização de um concurso com a API pública.
class SyncDrawOutcome {
  const SyncDrawOutcome({
    required this.draw,
    required this.replacedManualDraw,
    this.diff,
  });

  final DrawResult draw;
  final bool replacedManualDraw;
  final DrawComparisonDiff? diff;
}
