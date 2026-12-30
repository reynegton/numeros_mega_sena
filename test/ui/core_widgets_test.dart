import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_tokens.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/app_banner.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/app_empty_state.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/lottery_selector.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/page_scaffold.dart';

void main() {
  Future<void> pumpAtViewport(
    WidgetTester tester, {
    required Size size,
    required ThemeData theme,
    required Widget child,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  group('PageContainer', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;

      testWidgets(
        'centraliza com maxWidth 1040 e padding 24x20 em 1200px ($brightness)',
        (tester) async {
          const childKey = Key('page_container_child');

          await pumpAtViewport(
            tester,
            size: const Size(1200, 800),
            theme: theme,
            child: const PageContainer(
              child: SizedBox(
                key: childKey,
                height: 100,
              ),
            ),
          );

          final rect = tester.getRect(find.byKey(childKey));
          // 1040 maxWidth - 24 left - 24 right = 992
          expect(rect.width, 992);
          // Centralizado horizontalmente em 1200: (1200 - 1040) / 2 + 24 = 104
          expect(rect.left, 104);
          expect(rect.top, 20);
        },
      );

      testWidgets(
        'aplica padding 16 em 320px sem overflow ($brightness)',
        (tester) async {
          const childKey = Key('page_container_child_mobile');

          await pumpAtViewport(
            tester,
            size: const Size(320, 800),
            theme: theme,
            child: const PageContainer(
              child: SizedBox(
                key: childKey,
                height: 100,
              ),
            ),
          );

          final rect = tester.getRect(find.byKey(childKey));
          expect(rect.width, 288);
          expect(rect.left, 16);
          expect(rect.top, 16);
        },
      );
    }

    testWidgets('respeita padding e maxWidth customizados', (tester) async {
      const childKey = Key('custom_page_container_child');

      await pumpAtViewport(
        tester,
        size: const Size(1200, 800),
        theme: AppTheme.light,
        child: const PageContainer(
          maxWidth: 800,
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: SizedBox(
            key: childKey,
            height: 80,
          ),
        ),
      );

      final rect = tester.getRect(find.byKey(childKey));
      expect(rect.width, 780);
      expect(rect.top, 12);
    });
  });

  group('PageHeader', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;

      testWidgets(
        'exibe título à esquerda e ações à direita em 1200px ($brightness)',
        (tester) async {
          await pumpAtViewport(
            tester,
            size: const Size(1200, 800),
            theme: theme,
            child: PageContainer(
              child: PageHeader(
                title: 'Meus Bilhetes',
                subtitle: 'Acompanhe apostas avulsas, teimosinhas e bolões.',
                actions: [
                  OutlinedButton(
                    onPressed: () {},
                    child: const Text('Filtrar'),
                  ),
                  FilledButton(
                    onPressed: () {},
                    child: const Text('Novo Bilhete'),
                  ),
                ],
              ),
            ),
          );

          final titleRect = tester.getRect(find.text('Meus Bilhetes'));
          final filterRect = tester.getRect(find.text('Filtrar'));
          final newRect = tester.getRect(find.text('Novo Bilhete'));

          expect(titleRect.right, lessThan(filterRect.left));
          expect(filterRect.right, lessThan(newRect.left));
        },
      );

      testWidgets(
        'quebra ações com Wrap em 320px sem overflow ($brightness)',
        (tester) async {
          await pumpAtViewport(
            tester,
            size: const Size(320, 800),
            theme: theme,
            child: PageContainer(
              child: PageHeader(
                title: 'Conferência Histórica Completa',
                subtitle:
                    'Compare suas dezenas favoritas contra todos os concursos salvos.',
                actions: [
                  OutlinedButton(
                    onPressed: () {},
                    child: const Text('Importar Favorito'),
                  ),
                  FilledButton(
                    onPressed: () {},
                    child: const Text('Sincronizar Todos'),
                  ),
                ],
                trailing: IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
          );

          final subtitleRect = tester.getRect(
            find.text(
              'Compare suas dezenas favoritas contra todos os concursos salvos.',
            ),
          );
          final actionRect = tester.getRect(find.text('Importar Favorito'));

          expect(actionRect.top, greaterThanOrEqualTo(subtitleRect.bottom));
        },
      );
    }
  });

  group('AppBanner', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;

      for (final width in [320.0, 1200.0]) {
        testWidgets(
          'renderiza todos os 4 tons sem overflow em ${width.toInt()}px ($brightness)',
          (tester) async {
            final appColors = brightness == Brightness.dark
                ? AppColors.dark
                : AppColors.light;

            await pumpAtViewport(
              tester,
              size: Size(width, 800),
              theme: theme,
              child: SingleChildScrollView(
                child: PageContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppBanner(
                        key: const Key('banner_info'),
                        tone: AppBannerTone.info,
                        message:
                            'Informação de sincronização disponível para o próximo concurso.',
                        onDismiss: () {},
                      ),
                      const SizedBox(height: 12),
                      const AppBanner(
                        key: Key('banner_success'),
                        tone: AppBannerTone.success,
                        message: 'Todos os sorteios oficiais foram atualizados.',
                      ),
                      const SizedBox(height: 12),
                      AppBanner(
                        key: const Key('banner_warning'),
                        tone: AppBannerTone.warning,
                        message:
                            'Alguns concursos ainda estão marcados como provisórios.',
                        onDismiss: () {},
                      ),
                      const SizedBox(height: 12),
                      AppBanner(
                        key: const Key('banner_error'),
                        tone: AppBannerTone.error,
                        message:
                            'Não foi possível conectar à API oficial da Caixa neste momento.',
                        onDismiss: () {},
                      ),
                    ],
                  ),
                ),
              ),
            );

            expect(find.byIcon(Icons.info_outline), findsOneWidget);
            expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
            expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
            expect(find.byIcon(Icons.error_outline), findsOneWidget);

            // Verifica cores de container esperadas para os 4 tons.
            Container bannerContainer(String key) {
              return tester.widget<Container>(
                find.descendant(
                  of: find.byKey(Key(key)),
                  matching: find.byWidgetPredicate(
                    (w) => w is Container && w.decoration is BoxDecoration,
                  ),
                ).first,
              );
            }

            final infoBox =
                bannerContainer('banner_info').decoration! as BoxDecoration;
            final successBox =
                bannerContainer('banner_success').decoration! as BoxDecoration;
            final warningBox =
                bannerContainer('banner_warning').decoration! as BoxDecoration;
            final errorBox =
                bannerContainer('banner_error').decoration! as BoxDecoration;

            expect(infoBox.color, appColors.manualContainer);
            expect(successBox.color, appColors.positiveContainer);
            expect(warningBox.color, appColors.warningContainer);
            expect(errorBox.color, theme.colorScheme.errorContainer);

            // Verifica barra lateral de acento de 3px.
            expect(
              find.byWidgetPredicate(
                (w) => w is Positioned && w.width == 3 && w.left == 0,
              ),
              findsNWidgets(4),
            );
          },
        );
      }
    }

    testWidgets('aciona onDismiss ao tocar no botão fechar e suporta child', (
      tester,
    ) async {
      var dismissed = false;

      await pumpAtViewport(
        tester,
        size: const Size(320, 800),
        theme: AppTheme.light,
        child: PageContainer(
          child: AppBanner(
            tone: AppBannerTone.warning,
            onDismiss: () => dismissed = true,
            child: const Text('Conteúdo customizado no banner'),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppBanner),
          matching: find.byWidgetPredicate(
            (w) => w is Material && w.type == MaterialType.transparency,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Conteúdo customizado no banner'), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar aviso'));
      await tester.pump();
      expect(dismissed, isTrue);
    });

    testWidgets(
      'renderiza AppBanner com onDismiss fora de Scaffold usando Material próprio',
      (tester) async {
        var dismissed = false;
        tester.view.physicalSize = const Size(600, 400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Center(
              child: AppBanner(
                tone: AppBannerTone.info,
                message: 'Aviso exibido sem Scaffold ancestral.',
                onDismiss: () => dismissed = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(AppBanner),
            matching: find.byWidgetPredicate(
              (w) => w is Material && w.type == MaterialType.transparency,
            ),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Fechar aviso'));
        await tester.pump();
        expect(dismissed, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('AppEmptyState', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;

      for (final width in [320.0, 1200.0]) {
        testWidgets(
          'renderiza com subtleSurface e maxWidth 420 sem overflow em ${width.toInt()}px ($brightness)',
          (tester) async {
            var actionTapped = false;
            final appColors = brightness == Brightness.dark
                ? AppColors.dark
                : AppColors.light;

            const longDescription =
                'Cadastre seu primeiro bilhete para acompanhar os resultados '
                'dos sorteios oficiais da Mega-Sena com conferência automática '
                'e histórico detalhado.';

            await pumpAtViewport(
              tester,
              size: Size(width, 800),
              theme: theme,
              child: AppEmptyState(
                icon: Icons.confirmation_number_outlined,
                title: 'Nenhum bilhete cadastrado',
                description: longDescription,
                action: FilledButton.icon(
                  onPressed: () => actionTapped = true,
                  icon: const Icon(Icons.add),
                  label: const Text('Cadastrar bilhete'),
                ),
              ),
            );

            expect(find.text('Nenhum bilhete cadastrado'), findsOneWidget);
            expect(
              find.byIcon(Icons.confirmation_number_outlined),
              findsOneWidget,
            );

            // Verifica container tonal circular com subtleSurface.
            final iconContainer = tester.widget<Container>(
              find.ancestor(
                of: find.byIcon(Icons.confirmation_number_outlined),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Container &&
                      w.decoration is BoxDecoration &&
                      (w.decoration! as BoxDecoration).shape == BoxShape.circle,
                ),
              ),
            );
            expect(
              (iconContainer.decoration! as BoxDecoration).color,
              appColors.subtleSurface,
            );

            // Verifica maxWidth <= 420 utilizando descrição longa e Column interno.
            final columnRect = tester.getRect(
              find.descendant(
                of: find.byType(AppEmptyState),
                matching: find.byType(Column),
              ),
            );
            final descriptionRect = tester.getRect(find.text(longDescription));
            if (width >= 1200) {
              // 420 maxWidth - 16 left - 16 right = 388
              expect(columnRect.width, 388);
              expect(descriptionRect.width, lessThanOrEqualTo(388));
            } else {
              expect(columnRect.width, lessThanOrEqualTo(width));
              expect(descriptionRect.width, lessThanOrEqualTo(width - 32));
            }

            await tester.tap(find.text('Cadastrar bilhete'));
            await tester.pump();
            expect(actionTapped, isTrue);
          },
        );
      }
    }

    testWidgets('não dá overflow em janela muito baixa (320x200)', (
      tester,
    ) async {
      await pumpAtViewport(
        tester,
        size: const Size(320, 200),
        theme: AppTheme.light,
        child: AppEmptyState(
          icon: Icons.casino_outlined,
          title: 'Nenhum sorteio salvo',
          description:
              'Sincronize os resultados oficiais ou cadastre um concurso manual provisório.',
          action: OutlinedButton(
            onPressed: () {},
            child: const Text('Sincronizar'),
          ),
        ),
      );

      expect(find.text('Nenhum sorteio salvo'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  group('AppColors.accentFor', () {
    double contrastRatio(Color a, Color b) {
      final l1 = a.computeLuminance();
      final l2 = b.computeLuminance();
      return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
    }

    for (final brightness in [Brightness.light, Brightness.dark]) {
      final colors = brightness == Brightness.dark
          ? AppColors.dark
          : AppColors.light;

      test(
        'retorna paletas distintas e contraste WCAG AA >= 4.5:1 para todas as 5 modalidades ($brightness)',
        () {
          final megaAccent = colors.accentFor(LotteryGameType.megaSena);
          expect(megaAccent.foreground, colors.positive);
          expect(megaAccent.container, colors.positiveContainer);
          expect(megaAccent.onContainer, colors.onPositiveContainer);

          final seenForegrounds = <Color>{};
          for (final gameType in LotteryGameType.values) {
            final accent = colors.accentFor(gameType);
            expect(seenForegrounds.add(accent.foreground), isTrue);

            // Contraste do acento sobre card e canvas.
            expect(
              contrastRatio(accent.foreground, colors.card),
              greaterThanOrEqualTo(4.5),
              reason: '${gameType.name} foreground vs card ($brightness)',
            );
            expect(
              contrastRatio(accent.foreground, colors.canvas),
              greaterThanOrEqualTo(4.5),
              reason: '${gameType.name} foreground vs canvas ($brightness)',
            );

            // Contraste do texto onContainer sobre container.
            expect(
              contrastRatio(accent.onContainer, accent.container),
              greaterThanOrEqualTo(4.5),
              reason: '${gameType.name} onContainer vs container ($brightness)',
            );

            // Contraste de texto sobre botão/célula preenchida com foreground.
            final textOnForeground =
                ThemeData.estimateBrightnessForColor(accent.foreground) ==
                    Brightness.dark
                ? Colors.white
                : const Color(0xFF111815);
            expect(
              contrastRatio(textOnForeground, accent.foreground),
              greaterThanOrEqualTo(4.5),
              reason:
                  '${gameType.name} textOnForeground vs foreground ($brightness)',
            );
          }
        },
      );
    }
  });

  group('LotteryModalityBadge', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;
      final colors = brightness == Brightness.dark
          ? AppColors.dark
          : AppColors.light;

      testWidgets(
        'renderiza todas as modalidades com cores de acento e raio AppRadius.sm ($brightness)',
        (tester) async {
          await pumpAtViewport(
            tester,
            size: const Size(320, 800),
            theme: theme,
            child: PageContainer(
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final gameType in LotteryGameType.values)
                    LotteryModalityBadge(
                      key: Key('badge_${gameType.name}'),
                      gameType: gameType,
                    ),
                ],
              ),
            ),
          );

          for (final gameType in LotteryGameType.values) {
            final accent = colors.accentFor(gameType);
            final badgeFinder = find.byKey(Key('badge_${gameType.name}'));
            expect(
              find.descendant(
                of: badgeFinder,
                matching: find.text(gameType.spec.shortName),
              ),
              findsOneWidget,
            );

            final outerContainer = tester.widget<Container>(
              find.descendant(
                of: badgeFinder,
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Container &&
                      w.decoration is BoxDecoration &&
                      (w.decoration! as BoxDecoration).borderRadius ==
                          BorderRadius.circular(AppRadius.sm),
                ),
              ),
            );
            expect(
              (outerContainer.decoration! as BoxDecoration).color,
              accent.container,
            );

            final dotContainer = tester.widget<Container>(
              find.descendant(
                of: badgeFinder,
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Container &&
                      w.decoration is BoxDecoration &&
                      (w.decoration! as BoxDecoration).shape == BoxShape.circle,
                ),
              ),
            );
            expect(
              (dotContainer.decoration! as BoxDecoration).color,
              accent.foreground,
            );
          }
        },
      );
    }
  });

  group('LotteryFilterBar', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light;

      testWidgets(
        'exibe "Todas" e todas as modalidades em 320px sem overflow e alterna seleção ($brightness)',
        (tester) async {
          LotteryGameType? selected;
          final calls = <LotteryGameType?>[];

          await pumpAtViewport(
            tester,
            size: const Size(320, 800),
            theme: theme,
            child: PageContainer(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return LotteryFilterBar(
                    selected: selected,
                    onSelected: (next) {
                      calls.add(next);
                      setState(() => selected = next);
                    },
                  );
                },
              ),
            ),
          );

          expect(find.byType(ChoiceChip), findsNWidgets(6));
          expect(find.text('Todas'), findsOneWidget);
          for (final gameType in LotteryGameType.values) {
            expect(find.text(gameType.spec.displayName), findsOneWidget);
          }

          await tester.tap(find.text('Lotofácil'));
          await tester.pumpAndSettle();
          expect(selected, LotteryGameType.lotofacil);

          await tester.tap(find.text('Lotomania'));
          await tester.pumpAndSettle();
          expect(selected, LotteryGameType.lotomania);

          await tester.tap(find.text('Todas'));
          await tester.pumpAndSettle();
          expect(selected, isNull);
          expect(calls, [
            LotteryGameType.lotofacil,
            LotteryGameType.lotomania,
            null,
          ]);
        },
      );
    }

    testWidgets(
      'suporta includeAll = false e LotteryFilterBar.requiredLottery sem opção "Todas"',
      (tester) async {
        var selected = LotteryGameType.megaSena;

        await pumpAtViewport(
          tester,
          size: const Size(600, 400),
          theme: AppTheme.light,
          child: PageContainer(
            child: StatefulBuilder(
              builder: (context, setState) {
                return LotteryFilterBar.requiredLottery(
                  selected: selected,
                  onSelected: (next) => setState(() => selected = next),
                );
              },
            ),
          ),
        );

        expect(find.text('Todas'), findsNothing);
        expect(find.byType(ChoiceChip), findsNWidgets(5));

        // Tocar na modalidade já selecionada mantém seleção obrigatória.
        await tester.tap(find.text('Mega-Sena'));
        await tester.pumpAndSettle();
        expect(selected, LotteryGameType.megaSena);

        await tester.tap(find.text('Dupla Sena'));
        await tester.pumpAndSettle();
        expect(selected, LotteryGameType.duplaSena);
      },
    );
  });
}
