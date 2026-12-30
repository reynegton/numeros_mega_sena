import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/services/backup_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';

void main() {
  const service = BackupService();

  group('BackupService JSON', () {
    test(
      'faz round-trip completo com bilhete avulso, teimosinha, bolão, favoritos, sorteios manuais e settings',
      () {
        final exportedAt = DateTime.utc(2026, 12, 28, 15, 30);
        final tickets = <Ticket>[
          Ticket(
            id: 't-avulso',
            title: 'Bilhete Avulso',
            startContest: 2800,
            games: [
              TicketGame(
                id: 'g-1',
                numbers: [59, 4, 23, 12, 48, 35],
                label: 'Principal',
              ),
            ],
            amountPaid: 5.0,
            createdAt: DateTime.utc(2026, 12, 20, 10, 0),
          ),
          Ticket(
            id: 't-teimosinha',
            title: 'Teimosinha 4x',
            startContest: 2801,
            contestCount: 4,
            games: [
              TicketGame(
                id: 'g-2',
                numbers: [1, 2, 3, 4, 5, 6, 7],
                label: '7 dezenas',
              ),
            ],
            amountPaid: 140.0,
            createdAt: DateTime.utc(2026, 12, 21, 11, 0),
          ),
          Ticket(
            id: 't-bolao',
            title: 'Bolão da Firma, "VIP"',
            startContest: 2805,
            isBolao: true,
            totalShares: 10,
            myShares: 2,
            games: [
              TicketGame(
                id: 'g-3',
                numbers: [10, 20, 30, 40, 50, 60],
                label: 'Jogo A',
              ),
              TicketGame(
                id: 'g-4',
                numbers: [2, 14, 22, 33, 44, 55],
                label: 'Jogo B',
              ),
            ],
            amountPaid: 60.0,
            createdAt: DateTime.utc(2026, 12, 22, 12, 0),
            notes: 'Cotas pagas via Pix\nComprovante "OK", turma A.',
          ),
        ];

        final favorites = <FavoriteGame>[
          FavoriteGame(
            id: 'fav-1',
            name: 'Datas da família',
            numbers: [29, 3, 11, 17, 41, 52],
            createdAt: DateTime.utc(2026, 11, 1, 9, 0),
            notes: 'Usar na Mega da Virada',
          ),
        ];

        final manualDraws = <DrawResult>[
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [4, 12, 23, 35, 48, 59],
            drawDate: DateTime.utc(2026, 12, 23, 20, 0),
            senaPrize: 50000000.0,
            quinaPrize: 45000.5,
            quadraPrize: 950.25,
          ),
          DrawResult.manualProvisional(
            contestNumber: 2801,
            numbers: [1, 10, 20, 30, 40, 50],
          ),
        ];

        final settings = <String, String>{
          'theme': 'dark',
          'defaultContests': '1',
        };

        final json = service.exportToJson(
          tickets: tickets,
          favorites: favorites,
          manualDraws: manualDraws,
          settings: settings,
          exportedAt: exportedAt,
        );

        expect(json, contains('\n  "schemaVersion": 2,'));

        final snapshot = service.importFromJson(json);

        expect(snapshot.schemaVersion, AppBackupSnapshot.currentSchemaVersion);
        expect(snapshot.exportedAt, exportedAt);
        expect(snapshot.tickets, hasLength(3));
        expect(snapshot.tickets[0].games.single.numbers, [4, 12, 23, 35, 48, 59]);
        expect(snapshot.tickets[1].isTeimosinha, isTrue);
        expect(snapshot.tickets[1].contestCount, 4);
        expect(snapshot.tickets[2].isBolao, isTrue);
        expect(snapshot.tickets[2].totalShares, 10);
        expect(snapshot.tickets[2].myShares, 2);
        expect(
          snapshot.tickets[2].notes,
          'Cotas pagas via Pix\nComprovante "OK", turma A.',
        );

        expect(snapshot.favorites, hasLength(1));
        expect(snapshot.favorites.single.numbers, [3, 11, 17, 29, 41, 52]);
        expect(snapshot.favorites.single.notes, 'Usar na Mega da Virada');

        expect(snapshot.manualDraws, hasLength(2));
        expect(snapshot.manualDraws[0].hasPrizeBreakdown, isTrue);
        expect(snapshot.manualDraws[0].senaPrize, 50000000.0);
        expect(snapshot.manualDraws[1].hasPrizeBreakdown, isFalse);

        expect(snapshot.settings, settings);
      },
    );

    test('ignora simulações e sorteios api ao exportar manualDraws', () {
      final json = service.exportToJson(
        tickets: const [],
        favorites: const [],
        manualDraws: [
          DrawResult.simulation(numbers: [1, 2, 3, 4, 5, 6]),
          DrawResult(
            contestNumber: 2799,
            numbers: [7, 8, 9, 10, 11, 12],
            source: DrawSource.api,
          ),
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [13, 14, 15, 16, 17, 18],
          ),
        ],
        settings: const {},
      );

      final decoded = jsonDecode(json) as Map<String, dynamic>;
      final draws = decoded['manualDraws'] as List<Object?>;
      expect(draws, hasLength(1));
      expect((draws.single as Map<String, dynamic>)['contestNumber'], 2800);
    });

    test('lança BackupFormatException para JSON malformado', () {
      expect(
        () => service.importFromJson('{json-invalido'),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('lança BackupFormatException para schemaVersion ausente', () {
      final payload = jsonEncode({
        'exportedAt': DateTime.utc(2026, 12, 28).toIso8601String(),
        'tickets': [],
        'favorites': [],
        'manualDraws': [],
        'settings': {},
      });

      expect(
        () => service.importFromJson(payload),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('lança BackupFormatException para schemaVersion incompatível', () {
      final payload = jsonEncode({
        'schemaVersion': 99,
        'exportedAt': DateTime.utc(2026, 12, 28).toIso8601String(),
        'tickets': [],
        'favorites': [],
        'manualDraws': [],
        'settings': {},
      });

      expect(
        () => service.importFromJson(payload),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('lança BackupFormatException para dezenas inválidas', () {
      final payload = jsonEncode({
        'schemaVersion': 1,
        'exportedAt': DateTime.utc(2026, 12, 28).toIso8601String(),
        'tickets': [],
        'favorites': [
          {
            'id': 'fav-invalido',
            'name': 'Inválido',
            'numbers': [1, 2, 3, 4, 5, 61],
            'createdAt': DateTime.utc(2026, 12, 28).toIso8601String(),
          },
        ],
        'manualDraws': [],
        'settings': {},
      });

      expect(
        () => service.importFromJson(payload),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test(
      'faz round-trip v2 com múltiplas modalidades, secondaryNumbers e prizeTiers',
      () {
        final exportedAt = DateTime.utc(2026, 12, 29, 10, 0);
        final lotofacilNumbers = List<int>.generate(15, (i) => i + 1);
        final tickets = <Ticket>[
          Ticket(
            id: 't-loto',
            gameType: LotteryGameType.lotofacil,
            title: 'Lotofácil Bolão',
            startContest: 3200,
            games: [
              TicketGame(
                id: 'g-loto',
                numbers: lotofacilNumbers,
                gameType: LotteryGameType.lotofacil,
              ),
            ],
            amountPaid: 3.5,
            createdAt: DateTime.utc(2026, 12, 29, 9, 0),
          ),
        ];
        final favorites = <FavoriteGame>[
          FavoriteGame(
            id: 'fav-quina',
            name: 'Quina Favorita',
            numbers: [5, 10, 15, 20, 25],
            createdAt: DateTime.utc(2026, 12, 29, 9, 5),
            gameType: LotteryGameType.quina,
          ),
        ];
        final manualDraws = <DrawResult>[
          DrawResult.manualProvisional(
            contestNumber: 2700,
            gameType: LotteryGameType.duplaSena,
            numbers: [1, 2, 3, 4, 5, 6],
            secondaryNumbers: [10, 20, 30, 40, 45, 50],
            prizeTiers: const [
              PrizeTierResult(
                tier: 1,
                hitCount: 6,
                label: 'Sena',
                winners: 1,
                prize: 1000000.0,
              ),
            ],
            secondaryPrizeTiers: const [
              PrizeTierResult(
                tier: 2,
                hitCount: 5,
                label: 'Quina',
                winners: 5,
                prize: 4000.0,
              ),
            ],
          ),
        ];

        final json = service.exportToJson(
          tickets: tickets,
          favorites: favorites,
          manualDraws: manualDraws,
          settings: const {'active_lottery_type': 'lotofacil'},
          exportedAt: exportedAt,
        );

        final snapshot = service.importFromJson(json);
        expect(snapshot.schemaVersion, 2);
        expect(snapshot.tickets.single.gameType, LotteryGameType.lotofacil);
        expect(
          snapshot.tickets.single.games.single.gameType,
          LotteryGameType.lotofacil,
        );
        expect(snapshot.favorites.single.gameType, LotteryGameType.quina);
        expect(
          snapshot.manualDraws.single.gameType,
          LotteryGameType.duplaSena,
        );
        expect(
          snapshot.manualDraws.single.secondaryNumbers,
          [10, 20, 30, 40, 45, 50],
        );
        expect(snapshot.manualDraws.single.prizeTiers!.single.prize, 1000000.0);
        expect(
          snapshot.manualDraws.single.secondaryPrizeTiers!.single.label,
          'Quina',
        );
      },
    );

    test(
      'importa backup schemaVersion 1 legado assumindo Mega-Sena quando gameType está ausente',
      () {
        final legacyV1Json = jsonEncode({
          'schemaVersion': 1,
          'exportedAt': DateTime.utc(2026, 1, 1).toIso8601String(),
          'tickets': [
            {
              'id': 'legacy-t1',
              'title': 'Bilhete v1',
              'startContest': 2800,
              'contestCount': 1,
              'games': [
                {
                  'id': 'legacy-g1',
                  'numbers': [1, 2, 3, 4, 5, 6],
                  'label': 'Principal',
                },
              ],
              'isBolao': false,
              'totalShares': 1,
              'myShares': 1,
              'amountPaid': 6.0,
              'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
            },
          ],
          'favorites': [
            {
              'id': 'legacy-f1',
              'name': 'Favorito v1',
              'numbers': [7, 8, 9, 10, 11, 12],
              'createdAt': DateTime.utc(2026, 1, 1).toIso8601String(),
            },
          ],
          'manualDraws': [
            {
              'contestNumber': 2800,
              'numbers': [1, 2, 3, 4, 5, 6],
              'source': 'manual',
              'isSimulation': false,
              'senaPrize': 10000000.0,
            },
          ],
          'settings': {
            'simple_bet_price': '6.0',
          },
        });

        final snapshot = service.importFromJson(legacyV1Json);
        expect(snapshot.schemaVersion, 1);
        expect(snapshot.tickets.single.gameType, LotteryGameType.megaSena);
        expect(
          snapshot.tickets.single.games.single.gameType,
          LotteryGameType.megaSena,
        );
        expect(snapshot.favorites.single.gameType, LotteryGameType.megaSena);
        expect(snapshot.manualDraws.single.gameType, LotteryGameType.megaSena);
        expect(snapshot.manualDraws.single.senaPrize, 10000000.0);
      },
    );

    test('lança BackupFormatException para gameType desconhecido', () {
      final payload = jsonEncode({
        'schemaVersion': 2,
        'exportedAt': DateTime.utc(2026, 12, 28).toIso8601String(),
        'tickets': [],
        'favorites': [
          {
            'id': 'fav-unknown',
            'gameType': 'loteria_inexistente',
            'name': 'Desconhecida',
            'numbers': [1, 2, 3, 4, 5, 6],
            'createdAt': DateTime.utc(2026, 12, 28).toIso8601String(),
          },
        ],
        'manualDraws': [],
        'settings': {},
      });

      expect(
        () => service.importFromJson(payload),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test(
      'importa bilhete com gameType null no jogo herdando o gameType do bilhete',
      () {
        final payload = jsonEncode({
          'schemaVersion': 2,
          'exportedAt': DateTime.utc(2026, 12, 28).toIso8601String(),
          'tickets': [
            {
              'id': 'lf-t1',
              'gameType': 'lotofacil',
              'title': 'Bilhete Lotofácil',
              'startContest': 3200,
              'contestCount': 1,
              'games': [
                {
                  'id': 'lf-g1',
                  'gameType': null,
                  'numbers': [
                    1,
                    2,
                    3,
                    4,
                    5,
                    6,
                    7,
                    8,
                    9,
                    10,
                    11,
                    12,
                    13,
                    14,
                    15,
                  ],
                  'label': 'Principal',
                },
              ],
              'isBolao': false,
              'totalShares': 1,
              'myShares': 1,
              'amountPaid': 3.0,
              'createdAt': DateTime.utc(2026, 12, 28).toIso8601String(),
            },
          ],
          'favorites': [],
          'manualDraws': [],
          'settings': {},
        });

        final snapshot = service.importFromJson(payload);
        expect(snapshot.tickets.single.gameType, LotteryGameType.lotofacil);
        expect(
          snapshot.tickets.single.games.single.gameType,
          LotteryGameType.lotofacil,
        );
      },
    );
  });

  group('BackupService CSV', () {
    test('exporta múltiplas linhas com dezenas formatadas e escape RFC 4180', () {
      final tickets = <Ticket>[
        Ticket(
          id: 't-1',
          title: 'Bolão, "Especial"',
          startContest: 2800,
          contestCount: 2,
          isBolao: true,
          totalShares: 5,
          myShares: 1,
          games: [
            TicketGame(
              id: 'g-1',
              numbers: [4, 12, 23, 35, 48, 59],
              label: 'Jogo 1',
            ),
            TicketGame(
              id: 'g-2',
              numbers: [1, 2, 3, 4, 5, 6],
              label: 'Jogo, "B"',
            ),
          ],
          amountPaid: 25.5,
          createdAt: DateTime.utc(2026, 12, 20, 10, 0),
          notes: 'Linha 1\nLinha 2, "ok"',
        ),
      ];

      final csv = service.exportTicketsToCsv(tickets);
      expect(
        csv,
        startsWith(
          'id,titulo,concurso_inicial,qtd_concursos,bolao,total_cotas,minhas_cotas,valor_pago,criado_em,jogo_rotulo,dezenas,observacoes\n',
        ),
      );
      expect(csv, contains('"Bolão, ""Especial"""'));
      expect(csv, contains('"Jogo, ""B"""'));
      expect(csv, contains('04 12 23 35 48 59'));
      expect(csv, contains('01 02 03 04 05 06'));
      expect(csv, contains('"Linha 1\nLinha 2, ""ok"""'));
    });
  });
}
