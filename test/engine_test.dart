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
void playNight(GameEngine e, Map<int, int> actions, {Set<int> witnesses = const {}}) {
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
        if (n < 7) {
          expect(hasHerdeiro, isFalse);
        } else if (hasHerdeiro) {
          expect(e.family.length, 2);
          final hIdx = e.players.indexWhere((p) => p.role == Role.herdeiro);
          expect(e.family, isNot(contains(hIdx)));
        }
      }
    });

    test('reset preserva lastNames', () {
      final e = GameEngine();
      final names = ['Ana', 'Beto', 'Clara', 'Davi'];
      e.start(names);
      e.reset();
      expect(e.phase, Phase.setup);
      expect(e.players, isEmpty);
      expect(e.lastNames, names);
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

      // Noite 1: médico protege Alvo (2); assassino ataca Extra (4) -> Extra morre
      playNight(e, {0: 4, 1: 2});
      expect(e.medicLast, 2);
      expect(e.nightOptions(e.players[1]).map((p) => p.name), isNot(contains('Alvo')));

      // Noite 2: médico preso -> não age, medicLast deve resetar
      e.jailed = 1;
      e.phase = Phase.night;
      e.order = [0, 1, 2, 3];
      e.turn = 0;
      e.nightPicks.clear();
      playNight(e, {0: 3}); // mata Policial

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

      e.poisoned.add(2); // Alvo envenenado na noite anterior
      e.jailed = 2; // Alvo preso nesta noite
      playNight(e, {0: 2, 1: 2}); // Assassino e Chantagista miram Alvo preso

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

  group('Interações noturnas', () {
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

      // Esposa sai para a casa do Anfitrião enquanto Assassino ataca Esposa -> sobrevive
      playNight(e, {0: 1, 1: 2});
      expect(e.players[1].alive, isTrue);

      // Agora Esposa visita o Assassino -> morre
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

      // Testemunha olha, mas é morta na mesma noite -> vilão NÃO recebe nota
      playNight(e, {0: 1}, witnesses: {1});
      expect(e.players[1].alive, isFalse);
      expect(e.notes[0], isNull);

      // Cenário em que sobrevive -> vilão recebe nota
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
  });

  group('Votação, juiz, policial e vitória', () {
    test('voto duplo do juiz decide empate e cancela mandado se alvo for preso', () {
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
      e.castVote(3); // Assassino vota em Civil1
      e.uncover();
      e.castVote(0, weight: 2); // Juiz dá voto duplo no Assassino
      e.uncover();
      e.arrest(0); // Policial tenta prender Assassino (mas ele vai sair na votação)
      e.uncover();
      e.castVote(3); // Civil1 vota... em si mesmo só p/ empatar 2x2 se fosse peso 1 (aqui 2x2 -> empate!)

      expect(e.phase, Phase.voteResult);
      expect(e.report, contains('Empate'));
      expect(e.history.last, startsWith('Dia 1 · Veredito'));

      // Nova votação onde Assassino realmente sai -> mandado cancelado e inocentes vencem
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
    });

    test('herdeiro vence junto quando ambos os parentes morrem', () {
      final e = setupScenario([
        Player('Assassino', Role.assassino),
        Player('Herdeiro', Role.herdeiro),
        Player('Pai', Role.civil),
        Player('Mae', Role.civil),
      ]);
      e.family = [2, 3];
      e.players[2].alive = false;

      // Assassino mata Mae (3) -> vilões empatam 1x2? Não: vivos = Assassino, Herdeiro (1v1 -> vilões vencem)
      // E os dois parentes estão mortos -> herdeiro também vence!
      playNight(e, {0: 3});
      expect(e.phase, Phase.end);
      expect(e.winner, contains('vilões venceram'));
      expect(e.winner, contains('herdeiro'));
    });
  });
}
