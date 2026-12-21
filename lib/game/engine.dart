import 'dart:math';
import 'package:flutter/foundation.dart';
import 'models.dart';

enum Phase { setup, reveal, night, dawn, vote, voteResult, end }

/// Máquina de estados do jogo (modo local, um celular para todos).
class GameEngine extends ChangeNotifier {
  final _rng = Random();

  List<Player> players = [];
  Phase phase = Phase.setup;

  /// Índices dos jogadores que agem na fase atual, em ordem.
  List<int> order = [];
  int turn = 0;

  /// true = tela de "passe o celular" (esconde informação).
  bool covered = true;

  final Map<int, int> nightPicks = {};
  final Map<int, int> votes = {};
  final Map<int, int> voteWeight = {};

  /// Avisos privados, entregues no turno de votação do jogador.
  final Map<int, String> notes = {};

  /// Silenciados pelo chantagista (só valem no dia seguinte).
  final Set<int> silenced = {};

  /// Envenenados (morrem na próxima noite, salvo antídoto do médico).
  final Set<int> poisoned = {};

  /// Preso pelo policial (vale para a próxima noite).
  int? jailed;

  // Regras de equilíbrio.
  int? medicLast;
  bool medicSelfUsed = false;
  int? bullyLast;

  /// Parentes do herdeiro.
  List<int> family = [];

  /// Nomes da última partida (preservados ao reiniciar).
  List<String> lastNames = [];

  /// Testemunha que olhou na noite atual (só avisada aos vilões se sobreviver).
  int? witnessRevealed;

  /// Diário da mansão com todos os relatórios de amanhecer e vereditos.
  List<String> history = [];

  String? privateResult;
  String report = '';
  String? winner;
  int day = 1;

  Player get current => players[order[turn]];
  List<Player> get alive => players.where((p) => p.alive).toList();
  bool get meJailed => jailed == order[turn];

  /// O corno se vê como civil.
  Role displayRole(Player p) => p.role == Role.corno ? Role.civil : p.role;

  String? get cornoName =>
      players.where((p) => p.role == Role.corno).firstOrNull?.name;

  List<String> get familyNames => [for (final i in family) players[i].name];

  static const _helpers = [Role.cumplice, Role.chantagista, Role.envenenador];
  static const _innocentPool = [
    Role.seguranca,
    Role.vigia,
    Role.valentao,
    Role.jornalista,
    Role.esposa,
    Role.policial,
    Role.juiz,
    Role.testemunha,
    Role.corno,
    Role.herdeiro,
  ];

  void start(List<String> names) {
    final n = names.length;
    final nVil = n <= 5
        ? 1
        : n <= 8
            ? 2
            : n <= 12
                ? 3
                : 4;

    final roles = <Role>[Role.assassino];
    roles.addAll(([..._helpers]..shuffle(_rng)).take(nVil - 1));
    roles.addAll([Role.detetive, Role.medico]);

    final pool = [..._innocentPool]..shuffle(_rng);
    if (n < 7) pool.remove(Role.herdeiro);
    final specials = n - roles.length - 1; // sempre sobra 1 civil
    roles.addAll(pool.take(max(0, specials)));
    while (roles.length < n) {
      roles.add(Role.civil);
    }
    roles.shuffle(_rng);

    players = [for (var i = 0; i < n; i++) Player(names[i], roles[i])];

    family = [];
    final h = players.indexWhere((p) => p.role == Role.herdeiro);
    if (h >= 0) {
      final others = [
        for (var i = 0; i < n; i++)
          if (i != h) i
      ]..shuffle(_rng);
      family = others.take(2).toList();
    }

    lastNames = List.unmodifiable(names);
    day = 1;
    winner = null;
    nightPicks.clear();
    votes.clear();
    voteWeight.clear();
    notes.clear();
    silenced.clear();
    poisoned.clear();
    history.clear();
    jailed = null;
    medicLast = null;
    medicSelfUsed = false;
    bullyLast = null;
    witnessRevealed = null;
    _begin(Phase.reveal);
  }

  void reset() {
    players = [];
    phase = Phase.setup;
    notifyListeners();
  }

  void _begin(Phase p) {
    phase = p;
    order = [
      for (var i = 0; i < players.length; i++)
        if (players[i].alive) i
    ];
    turn = 0;
    covered = true;
    privateResult = null;
    if (p == Phase.night) {
      nightPicks.clear();
      witnessRevealed = null;
    }
    if (p == Phase.vote) {
      votes.clear();
      voteWeight.clear();
    }
    notifyListeners();
  }

  void _addNote(int idx, String text) {
    final old = notes[idx];
    notes[idx] = old == null ? text : '$old\n\n$text';
  }

  /// O jogador tem algo a fazer à noite?
  bool hasNightAction(Player p) => switch (p.role) {
        Role.assassino ||
        Role.chantagista ||
        Role.envenenador ||
        Role.detetive ||
        Role.medico ||
        Role.seguranca ||
        Role.vigia ||
        Role.esposa =>
          true,
        Role.jornalista || Role.testemunha => !p.usedAbility,
        Role.cumplice ||
        Role.juiz ||
        Role.policial ||
        Role.corno ||
        Role.valentao ||
        Role.herdeiro ||
        Role.civil =>
          false,
      };

  /// Alvos possíveis para a ação noturna de [me].
  List<Player> nightOptions(Player me) {
    final myIdx = players.indexOf(me);
    return alive.where((p) {
      final i = players.indexOf(p);
      if (me.role == Role.medico) {
        if (i == medicLast) return false;
        if (i == myIdx && medicSelfUsed) return false;
        return true;
      }
      return i != myIdx;
    }).toList();
  }

  void uncover() {
    covered = false;
    if (phase == Phase.vote) {
      final idx = order[turn];
      final lines = <String>[];
      final note = notes.remove(idx);
      if (note != null) lines.add(note);
      if (silenced.contains(idx)) {
        lines.add('🤐 Você foi silenciado e não pode votar hoje.');
      }
      privateResult = lines.isEmpty ? null : lines.join('\n\n');
    }
    notifyListeners();
  }

  /// Fecha o aviso privado da votação.
  void dismissNotice() {
    privateResult = null;
    if (phase == Phase.vote && silenced.contains(order[turn])) {
      nextTurn();
    } else {
      notifyListeners();
    }
  }

  void nextTurn() {
    privateResult = null;
    if (turn + 1 < order.length) {
      turn++;
      covered = true;
      notifyListeners();
      return;
    }
    switch (phase) {
      case Phase.reveal:
        _begin(Phase.night);
      case Phase.night:
        _resolveNight();
      case Phase.vote:
        _resolveVote();
      default:
        break;
    }
  }

  void pickNight(int target) {
    final idx = order[turn];
    final me = players[idx];
    nightPicks[idx] = target;

    if (me.role == Role.medico) {
      medicLast = target;
      if (target == idx) medicSelfUsed = true;
    }
    if (me.role == Role.jornalista) me.usedAbility = true;

    if (me.role == Role.detetive) {
      final t = players[target];
      privateResult = t.role == Role.assassino
          ? '${t.name} é SUSPEITO!'
          : '${t.name} parece inocente.';
      notifyListeners();
    } else {
      nextTurn();
    }
  }

  void skipNight() => nextTurn();

  /// Testemunha assustada: recebe uma pista, mas os vilões descobrem quem ela é.
  void witnessAct() {
    final me = players[order[turn]];
    me.usedAbility = true;

    final killers = alive.where((p) => p.role == Role.assassino).toList();
    if (killers.isEmpty) {
      privateResult = 'Você não viu nada de útil.';
    } else {
      final real = killers[_rng.nextInt(killers.length)];
      final decoys = alive
          .where((p) => p != me && p.role != Role.assassino)
          .toList()
        ..shuffle(_rng);
      final suspects = [real, ...decoys.take(2)]..shuffle(_rng);
      privateResult =
          'Um destes é o assassino: ${suspects.map((p) => p.name).join(', ')}.';
    }

    witnessRevealed = order[turn];
    notifyListeners();
  }

  void castVote(int target, {int weight = 1}) {
    final idx = order[turn];
    votes[idx] = target;
    voteWeight[idx] = weight;
    if (weight > 1) players[idx].usedAbility = true;
    nextTurn();
  }

  /// Policial: no lugar do voto, prende alguém para a próxima noite.
  void arrest(int target) {
    players[order[turn]].usedAbility = true;
    jailed = target;
    nextTurn();
  }

  void continueFromReport() {
    if (phase == Phase.dawn) {
      _begin(Phase.vote);
    } else if (phase == Phase.voteResult) {
      _begin(Phase.night);
    }
  }

  void _resolveNight() {
    int? kill, save, guard, guardian, silence, news, watch, watcher, poison;
    final visits = <int, int>{}; // esposa -> anfitrião

    nightPicks.forEach((actor, t) {
      switch (players[actor].role) {
        case Role.assassino:
          kill ??= t;
        case Role.medico:
          save = t;
        case Role.seguranca:
          guard = t;
          guardian = actor;
        case Role.chantagista:
          silence = t;
        case Role.envenenador:
          poison = t;
        case Role.jornalista:
          news = t;
        case Role.vigia:
          watch = t;
          watcher = actor;
        case Role.esposa:
          visits[actor] = t;
        default:
          break;
      }
    });

    // Se o médico não agiu nesta noite (ex.: estava preso), libera repetir o alvo anterior.
    if (save == null) medicLast = null;

    final deaths = <String>[];
    final extras = <String>[];

    // 1) Veneno da noite anterior (o antídoto é a proteção do médico; a cadeia adia o efeito).
    final stillPoisoned = <int>{};
    for (final p in poisoned.toList()) {
      if (!players[p].alive) continue;
      if (save == p) continue;
      if (p == jailed) {
        stillPoisoned.add(p);
        continue;
      }
      players[p].alive = false;
      deaths.add('🧪 ${players[p].name} morreu envenenado(a). '
          'Era: ${players[p].role.nome}.');
    }
    poisoned
      ..clear()
      ..addAll(stillPoisoned);

    // 2) Esposa infiel que dormiu com o assassino.
    visits.forEach((e, h) {
      if (players[e].alive && players[h].role == Role.assassino) {
        players[e].alive = false;
        deaths.add('💔 ${players[e].name} foi encontrada sem vida. '
            'Era: ${players[e].role.nome}.');
      }
    });

    // 3) Ataque do assassino.
    final k = kill;
    final g = guardian;
    if (k != null &&
        players[k].alive &&
        k != jailed &&
        !visits.containsKey(k) &&
        save != k) {
      final victim = players[k];
      if (guard == k && g != null && players[g].alive) {
        players[g].alive = false;
        deaths.add('🛡️ ${players[g].name} se sacrificou para proteger '
            '${victim.name}! Era: ${players[g].role.nome}.');
      } else if (victim.role == Role.valentao && bullyLast != day - 1) {
        bullyLast = day;
        _addNote(
            k,
            '💪 Alguém tentou te matar esta noite e você resistiu! '
            'Se tentarem de novo na próxima noite, você morre.');
      } else {
        victim.alive = false;
        deaths.add('${victim.name} foi encontrado sem vida na mansão. '
            'Era: ${victim.role.nome}.');
        visits.forEach((e, h) {
          if (h == k && players[e].alive) {
            players[e].alive = false;
            deaths.add('💔 ${players[e].name} foi encontrada sem vida. '
                'Era: ${players[e].role.nome}.');
          }
        });
      }
    }

    if (deaths.isEmpty) deaths.add('Noite tranquila. Ninguém morreu.');

    // 3.5) Testemunha assustada: só denuncia seu nome se sobreviver à noite.
    if (witnessRevealed != null && players[witnessRevealed!].alive) {
      final wName = players[witnessRevealed!].name;
      for (var i = 0; i < players.length; i++) {
        if (players[i].alive && players[i].role.vilao) {
          _addNote(i, '😨 A testemunha assustada é $wName!');
        }
      }
    }
    witnessRevealed = null;

    // 4) Vigia: quem visitou a casa observada.
    final w = watch;
    final wr = watcher;
    if (w != null && wr != null && players[wr].alive) {
      final visitors = nightPicks.entries
          .where((e) => e.value == w && e.key != wr)
          .map((e) => players[e.key].name)
          .toList()
        ..sort();
      _addNote(
        wr,
        visitors.isEmpty
            ? '🔭 Ninguém visitou ${players[w].name} esta noite.'
            : '🔭 Visitaram ${players[w].name} esta noite: ${visitors.join(', ')}.',
      );
    }

    // 5) Novo envenenamento.
    final po = poison;
    if (po != null && players[po].alive && po != jailed) {
      poisoned.add(po);
      _addNote(
          po,
          '🧪 Você foi envenenado! Morrerá na próxima noite, '
          'a menos que o médico te proteja. Avise-o!');
    }

    // 6) Chantagista (a cadeia também protege contra ameaça).
    silenced.clear();
    final s = silence;
    if (s != null && players[s].alive && s != jailed) {
      silenced.add(s);
      extras.add('🤐 ${players[s].name} recebeu uma ameaça e ficará calado hoje.');
    }

    // 7) Jornalista.
    final nw = news;
    if (nw != null) {
      extras.add('📰 EXTRA! Uma matéria anônima revela: '
          '${players[nw].name} é ${players[nw].role.nome}.');
    }

    // 8) Cadeia.
    final j = jailed;
    if (j != null && players[j].alive) {
      extras.add('🚔 ${players[j].name} passou a noite na cadeia.');
    }
    jailed = null;

    report = [...deaths, ...extras].join('\n\n');
    history.add('Noite $day\n$report');
    _after(Phase.dawn);
  }

  void _resolveVote() {
    final tally = <int, int>{};
    votes.forEach((voter, t) {
      tally[t] = (tally[t] ?? 0) + (voteWeight[voter] ?? 1);
    });

    if (tally.isEmpty) {
      report = 'Ninguém votou. Ninguém foi preso.';
    } else {
      final max = tally.values.reduce((a, b) => a > b ? a : b);
      final top = tally.entries.where((e) => e.value == max).map((e) => e.key);
      if (top.length == 1) {
        final out = top.first;
        final p = players[out];
        p.alive = false;
        if (jailed == out) jailed = null;
        report = '${p.name} foi preso pela maioria dos votos. Era: ${p.role.nome}.';
      } else {
        report = 'Empate! Ninguém foi preso.';
      }
    }
    silenced.clear();
    history.add('Dia $day · Veredito\n$report');
    day++;
    _after(Phase.voteResult);
  }

  void _after(Phase next) {
    final killers = alive
        .where((p) => p.role == Role.assassino || p.role == Role.envenenador)
        .length;
    final v = alive.where((p) => p.role.vilao).length;
    final inocentes = alive.length - v;

    String? normal;
    if (killers == 0) {
      normal = 'Os inocentes venceram!';
    } else if (v >= inocentes) {
      normal = 'Os vilões venceram!';
    }

    var herdeiroVence = false;
    final h = players.indexWhere((p) => p.role == Role.herdeiro);
    if (h >= 0 &&
        players[h].alive &&
        family.isNotEmpty &&
        family.every((i) => !players[i].alive)) {
      herdeiroVence = true;
    }

    if (herdeiroVence) {
      winner = normal == null
          ? 'O herdeiro reivindicou a mansão e venceu!'
          : '$normal E o herdeiro também venceu!';
    } else {
      winner = normal;
    }
    phase = winner != null ? Phase.end : next;
    notifyListeners();
  }
}
