import 'package:flutter_test/flutter_test.dart';
import 'package:caso_fechado/game/engine.dart';
import 'package:caso_fechado/game/models.dart';

/// Helper para montar cenários determinísticos no [GameEngine].
GameEngine setupScenario(List<Player> players, {int day = 1}) {
  final e = GameEngine();
  e.players = players;
  e.day = day;
  e.phase = Phase.night;
  e.order = [
    for (var i = 0; i < players.length; i++)
      if (players[i].alive) i,
  ];
  e.turn = 0;
  e.covered = false;
  return e;
}

/// Avança os turnos da noite atual executando [actions] por índice do jogador.
void playNight(
  GameEngine e,
  Map<int, int> actions, {
  Set<int> witnesses = const {},
  Set<int> sabotages = const {},
  Set<int> ignites = const {},
  Map<int, (int, int)> perito = const {},
}) {
  while (e.phase == Phase.night) {
    final idx = e.order[e.turn];
    e.uncover();
    if (e.meJailed) {
      e.nextTurn();
      continue;
    }
    if (witnesses.contains(idx)) {
      e.witnessAct();
      e.nextTurn();
      continue;
    }
    if (sabotages.contains(idx)) {
      e.sabotageAct();
      continue;
    }
    if (ignites.contains(idx)) {
      e.igniteAct();
      continue;
    }
    final pair = perito[idx];
    if (pair != null) {
      e.pickNightPair(pair.$1, pair.$2);
      continue;
    }
    final target = actions[idx];
    if (target != null) {
      e.pickNight(target);
      if (e.privateResult != null) e.nextTurn();
    } else {
      e.skipNight();
    }
  }
}

void main() {
  group('start & reset', () {
    test('distribui papéis conforme o número de jogadores', () {
      for (final n in [4, 5, 6, 7, 12, 16]) {
        final e = GameEngine();
        e.start([for (var i = 0; i < n; i++) 'P$i']);
        expect(e.players.length, n);
        expect(e.players.where((p) => p.role == Role.assassino).length, 1);
        expect(e.players.where((p) => p.role == Role.detetive).length, 1);
        expect(e.players.where((p) => p.role == Role.medico).length, 1);
        expect(e.players.any((p) => p.role == Role.civil), isTrue);

        final expectedVil = n <= 5
            ? 1
            : n <= 8
                ? 2
                : n <= 12
                    ? 3
                    : 4;
        expect(e.players.where((p) => p.role.vilao).length, expectedVil);

        final hasHerdeiro = e.players.any((p) => p.role == Role.herdeiro);
        if (hasHerdeiro) {
          expect(e.family.length, 2);
          final hIdx = e.players.indexWhere((p) => p.role == Role.herdeiro);
          expect(e.family, isNot(contains(hIdx)));
        }

        final confCount = e.players.where((p) => p.role == Role.confidente).length;
        expect(confCount == 0 || confCount == 2, isTrue);
      }
    });

    test('reset preserva lastNames e lastProfiles', () {
      final e = GameEngine();
      final profiles = [
        PlayerProfile('Ana', emoji: '🦊', colorValue: 0xFFEF6C57),
        PlayerProfile('Beto'),
        PlayerProfile('Clara'),
        PlayerProfile('Davi'),
      ];
      e.start([for (final p in profiles) p.name], profiles: profiles);
      expect(e.players.first.avatarEmoji, '🦊');
      e.reset();
      expect(e.phase, Phase.setup);
      expect(e.players, isEmpty);
      expect(e.lastNames, ['Ana', 'Beto', 'Clara', 'Davi']);
      expect(e.lastProfiles.first.emoji, '🦊');
    });

    test('baralho personalizado respeita papéis habilitados e mute de som', () {
      final e = GameEngine();
      e.applyDeckPreset({Role.assassino, Role.detetive, Role.civil});
      e.start(['A', 'B', 'C', 'D', 'E']);
      for (final p in e.players) {
        expect(
          {Role.assassino, Role.detetive, Role.civil}.contains(p.role),
          isTrue,
        );
      }
      expect(e.sound.muted, isFalse);
      e.toggleSound();
      expect(e.sound.muted, isTrue);
    });

    test('modo manual de funções exatas monta exatamente os papéis escolhidos', () {
      final e = GameEngine();
      e.setRandomRolesMode(false);
      e.exactRoleCounts
        ..clear()
        ..addAll({
          Role.assassino: 1,
          Role.detetive: 1,
          Role.bodeExpiatorio: 1,
          Role.civil: 2,
        });
      expect(e.exactTotalCount, 5);
      e.start(['A', 'B', 'C', 'D', 'E']);
      expect(e.players.where((p) => p.role == Role.assassino).length, 1);
      expect(e.players.where((p) => p.role == Role.detetive).length, 1);
      expect(e.players.where((p) => p.role == Role.bodeExpiatorio).length, 1);
      expect(e.players.where((p) => p.role == Role.civil).length, 2);
    });
  });

  group('Médico e cadeia', () {
    test('médico preso limpa medicLast e pode repetir alvo na noite seguinte', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Médico', Role.medico),
        Player('Alvo', Role.civil),
        Player('Policial', Role.policial),
        Player('Extra', Role.civil),
      ]);

      playNight(e, {0: 4, 1: 2});
      expect(e.medicLast, 2);
      expect(e.nightOptions(e.players[1]).map((p) => p.name), isNot(contains('Alvo')));

      e.jailed = 1;
      e.phase = Phase.night;
      e.order = [0, 1, 2, 3];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 3});

      expect(e.medicLast, isNull);
      expect(e.nightOptions(e.players[1]).map((p) => p.name), contains('Alvo'));
    });

    test('cadeia adia efeito do veneno da noite anterior e bloqueia chantagista', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Chantagista', Role.chantagista),
        Player('Alvo', Role.civil),
        Player('Civil2', Role.civil),
        Player('Civil3', Role.civil),
      ]);

      e.poisoned.add(2);
      e.jailed = 2;
      playNight(e, {0: 2, 1: 2});

      expect(e.players[2].alive, isTrue);
      expect(e.poisoned, contains(2));
      expect(e.silenced, isEmpty);
    });

    test('médico cura veneno mesmo com alvo preso', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Médico', Role.medico),
        Player('Alvo', Role.civil),
        Player('Civil2', Role.civil),
        Player('Civil3', Role.civil),
      ]);

      e.poisoned.add(2);
      e.jailed = 2;
      playNight(e, {0: 2, 1: 2});

      expect(e.players[2].alive, isTrue);
      expect(e.poisoned, isEmpty);
    });
  });

  group('Novos papéis de vilões', () {
    test('falsificador faz inocente parecer suspeito para detetive e não repete alvo', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Falsificador', Role.falsificador),
        Player('Detetive', Role.detetive),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      playNight(e, {0: 4, 1: 3, 2: 3});
      expect(e.notes[2], contains('SUSPEITO'));
      expect(e.nightOptions(e.players[1]).map((p) => p.name), isNot(contains('Civil1')));
    });

    test('limpador oculta o papel da vítima no amanhecer', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Limpador', Role.limpador),
        Player('Detetive', Role.detetive),
        Player('Civil1', Role.civil),
      ]);

      playNight(e, {0: 2, 1: 2});
      expect(e.players[2].alive, isFalse);
      expect(e.players[1].usedAbility, isTrue);
      expect(e.report, contains('evidências apagadas'));
      expect(e.report, isNot(contains('Era: Detetive')));
    });

    test('sabotador bloqueia pistas de detetive, vigia, perito, fofoqueira e médium', () {
      final e = setupScenario([
        Player('Sabotador', Role.sabotador),
        Player('Detetive', Role.detetive),
        Player('Vigia', Role.vigia),
        Player('Perito', Role.perito),
        Player('Fofoqueira', Role.fofoqueira),
        Player('Assassino', Role.assassino),
        Player('Civil1', Role.civil),
      ]);

      playNight(
        e,
        {1: 5, 2: 6, 4: 5, 5: 6},
        sabotages: {0},
        perito: {3: (1, 5)},
      );

      expect(e.report, contains('apagão'));
      for (final idx in [1, 2, 3, 4]) {
        expect(e.notes[idx], contains('apagão'));
      }
    });

    test('infiltrado assume como assassino quando o principal morre', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Infiltrado', Role.infiltrado),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
        Player('Civil3', Role.civil),
      ]);

      e.phase = Phase.vote;
      e.order = [0, 1, 2, 3, 4];
      e.turn = 0;
      for (var i = 0; i < 5; i++) {
        e.uncover();
        e.castVote(i == 0 ? 2 : 0);
      }

      expect(e.players[0].alive, isFalse);
      expect(e.players[1].role, Role.assassino);
      expect(e.players[1].originalRole, Role.infiltrado);
      expect(e.notes[1], contains('assumiu o lugar'));
      expect(e.phase, Phase.voteResult);
    });
  });

  group('Novos papéis inocentes', () {
    test('perito compara times e fofoqueira detecta quem saiu de casa', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Perito', Role.perito),
        Player('Fofoqueira', Role.fofoqueira),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
        Player('Civil3', Role.civil),
      ]);

      // Fofoqueira observa Civil1 (dormiu em casa); Perito compara Assassino vs Civil2 (diferentes)
      playNight(e, {0: 5, 2: 3}, perito: {1: (0, 4)});
      expect(e.notes[1], contains('TIMES DIFERENTES'));
      expect(e.notes[2], contains('dormindo'));
    });

    test('médium consulta visitantes de quem morreu à noite', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Médium', Role.medium),
        Player('Médico', Role.medico),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      // Noite 1: ninguém morreu ainda
      expect(e.hasNightAction(e.players[1]), isFalse);
      // Assassino mata Civil1 (3), Médico salva Civil2 (4)
      playNight(e, {0: 3, 2: 4});
      expect(e.players[3].alive, isFalse);

      // Noite 2: Médium consulta Civil1 (3)
      e.day = 2;
      e.phase = Phase.night;
      e.order = [0, 1, 2, 4];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 4, 1: 3, 2: 4});
      expect(e.notes[1], contains('Assassino'));
    });

    test('vingador atira ao morrer à noite e pode virar a vitória', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Vingador', Role.vingador),
        Player('Civil1', Role.civil),
      ]);

      playNight(e, {0: 1});
      expect(e.players[1].alive, isFalse);
      expect(e.pendingRevenge, 1);
      expect(e.phase, Phase.dawn);

      e.continueFromReport();
      expect(e.phase, Phase.revenge);
      e.uncover();
      e.revengePick(0); // Vingador leva o último Assassino junto!

      expect(e.players[0].alive, isFalse);
      expect(e.phase, Phase.end);
      expect(e.winner, 'Os inocentes venceram!');
    });
  });

  group('Novos papéis neutros', () {
    test('bode expiatório vence sozinho ao ser preso na votação', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Bode', Role.bodeExpiatorio),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);
      e.phase = Phase.vote;
      e.order = [0, 1, 2, 3];
      e.turn = 0;

      for (var i = 0; i < 4; i++) {
        e.uncover();
        e.castVote(1);
      }

      expect(e.phase, Phase.end);
      expect(e.winner, contains('Bode expiatório'));
    });

    test('caçador de cabeças vence na votação ou vira bode expiatório se alvo morrer à noite', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Caçador', Role.cacadorCabecas),
        Player('Alvo', Role.civil),
        Player('Civil2', Role.civil),
      ]);
      e.headhunterTarget = 2;
      playNight(e, {0: 2});

      expect(e.players[2].alive, isFalse);
      expect(e.players[1].role, Role.bodeExpiatorio);
      expect(e.notes[1], contains('Bode expiatório'));

      final e2 = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Caçador', Role.cacadorCabecas),
        Player('Alvo', Role.civil),
        Player('Civil2', Role.civil),
      ]);
      e2.headhunterTarget = 2;
      e2.phase = Phase.vote;
      e2.order = [0, 1, 2, 3];
      e2.turn = 0;
      for (var i = 0; i < 4; i++) {
        e2.uncover();
        e2.castVote(2);
      }
      expect(e2.phase, Phase.end);
      expect(e2.winner, contains('Caçador de cabeças'));
    });

    test('incendiário encharca e queima todos os marcados de uma vez', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Incendiário', Role.incendiario),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
        Player('Civil3', Role.civil),
      ]);

      // Noite 1: Incendiário encharca Assassino (0); Assassino mata Civil3 (4)
      playNight(e, {0: 4, 1: 0});
      expect(e.doused, contains(0));

      // Noite 2: Incendiário encharca Civil1 (2); Assassino mata Civil2 (3)
      e.day = 2;
      e.phase = Phase.night;
      e.order = [0, 1, 2, 3];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 3, 1: 2});
      expect(e.doused, containsAll([0, 2]));

      // Noite 3: Incendiário acende o fósforo enquanto Assassino mira Civil1 -> Incendiário vence!
      e.day = 3;
      e.phase = Phase.night;
      e.order = [0, 1, 2];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 2}, ignites: {1});

      expect(e.players[0].alive, isFalse);
      expect(e.players[2].alive, isFalse);
      expect(e.phase, Phase.end);
      expect(e.winner, contains('Incendiário'));
    });

    test('maníaco mata de forma independente e vence sozinho', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Maníaco', Role.maniaco),
        Player('Civil1', Role.civil),
      ]);

      playNight(e, {0: 2, 1: 0});
      expect(e.players[0].alive, isFalse);
      expect(e.players[2].alive, isFalse);
      expect(e.phase, Phase.end);
      expect(e.winner, contains('Maníaco'));
    });

    test('camaleão assume o papel do alvo quando ele morre', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Camaleão', Role.camaleao),
        Player('Detetive', Role.detetive),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      playNight(e, {0: 2, 1: 2});
      expect(e.players[2].alive, isFalse);
      expect(e.players[1].role, Role.detetive);
      expect(e.players[1].originalRole, Role.camaleao);
      expect(e.notes[1], contains('Detetive'));
    });
  });

  group('Interações clássicas e votação', () {
    test('segurança morre no lugar do protegido', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Segurança', Role.seguranca),
        Player('VIP', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      playNight(e, {0: 2, 1: 2});
      expect(e.players[1].alive, isFalse);
      expect(e.players[2].alive, isTrue);
      expect(e.history, hasLength(1));
      expect(e.history.first, startsWith('Noite 1'));
    });

    test('esposa infiel escapa se estiver fora, mas morre se visitar assassino', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Esposa', Role.esposa),
        Player('Anfitriao', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      playNight(e, {0: 1, 1: 2});
      expect(e.players[1].alive, isTrue);

      e.phase = Phase.night;
      e.order = [0, 1, 2, 3];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 3, 1: 0});
      expect(e.players[1].alive, isFalse);
    });

    test('valentão resiste ao primeiro ataque e morre se atacado na noite seguinte', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Valentão', Role.valentao),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      playNight(e, {0: 1});
      expect(e.players[1].alive, isTrue);
      expect(e.bullyLast, 1);
      expect(e.notes[1], isNotNull);

      e.day = 2;
      e.phase = Phase.night;
      e.order = [0, 1, 2, 3];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 1});
      expect(e.players[1].alive, isFalse);
    });

    test('testemunha só denuncia aos vilões se sobreviver à noite', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Testemunha', Role.testemunha),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);

      playNight(e, {0: 1}, witnesses: {1});
      expect(e.players[1].alive, isFalse);
      expect(e.notes[0], isNull);

      final e2 = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Testemunha', Role.testemunha),
        Player('Civil1', Role.civil),
        Player('Civil2', Role.civil),
      ]);
      playNight(e2, {0: 2}, witnesses: {1});
      expect(e2.players[1].alive, isTrue);
      expect(e2.notes[0], contains('Testemunha'));
    });

    test('voto duplo do juiz, cancelamento de mandado e herdeiro', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Juiz', Role.juiz),
        Player('Policial', Role.policial),
        Player('Civil1', Role.civil),
      ]);
      e.phase = Phase.vote;
      e.order = [0, 1, 2, 3];
      e.turn = 0;

      e.uncover();
      e.castVote(3);
      e.uncover();
      e.castVote(0, weight: 2);
      e.uncover();
      e.arrest(0);
      e.uncover();
      e.castVote(3);

      expect(e.phase, Phase.voteResult);
      expect(e.report, contains('Empate'));

      e.phase = Phase.vote;
      e.order = [0, 1, 2, 3];
      e.turn = 0;
      e.votes.clear();
      e.voteWeight.clear();
      e.jailed = 0;

      e.uncover();
      e.castVote(3);
      e.uncover();
      e.castVote(0);
      e.uncover();
      e.castVote(0);
      e.uncover();
      e.castVote(0);

      expect(e.players[0].alive, isFalse);
      expect(e.jailed, isNull);
      expect(e.phase, Phase.end);
      expect(e.winner, 'Os inocentes venceram!');

      final eh = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Herdeiro', Role.herdeiro),
        Player('Pai', Role.civil),
        Player('Mae', Role.civil),
      ]);
      eh.family = [2, 3];
      eh.players[2].alive = false;

      playNight(eh, {0: 3});
      expect(eh.phase, Phase.end);
      expect(eh.winner, contains('vilões venceram'));
      expect(eh.winner, contains('herdeiro'));
    });
  });
}
