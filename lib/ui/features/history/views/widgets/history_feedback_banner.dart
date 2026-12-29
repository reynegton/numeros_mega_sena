import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_banner.dart';

/// Banner de feedback (erro, sucesso ou informativo) exibido na tela de conferência histórica.
class HistoryFeedbackBanner extends StatelessWidget {
  const HistoryFeedbackBanner({
    super.key,
    required this.message,
    this.tone = AppBannerTone.info,
    this.icon,
    this.onDismiss,
  });

  final String message;
  final AppBannerTone tone;
  final IconData? icon;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return AppBanner(
      tone: tone,
      message: message,
      icon: icon,
      onDismiss: onDismiss,
      dismissTooltip: 'Fechar aviso',
    );
  }
}
