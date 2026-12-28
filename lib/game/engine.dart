import 'dart:math';
import 'package:flutter/foundation.dart';
import 'models.dart';
import 'player_library.dart';
import 'sound.dart';

enum Phase { setup, reveal, night, dawn, vote, voteResult, revenge, end }

/// Máquina de estados do jogo (modo local, um celular para todos).
class GameEngine extends ChangeNotifier {
  final _rng = Random();
  final SoundService sound = SoundService();
  final PlayerLibrary library = PlayerLibrary();

  /// Papéis habilitados para sorteio (modo aleatório) e contagens exatas (modo manual).
  Set<Role> enabledRoles = Role.values.toSet();
  bool randomRolesMode = true;
  final Map<Role, int> exactRoleCounts = {
    Role.assassino: 1,
    Role.detetive: 1,
    Role.medico: 1,
    Role.civil: 2,
  };

  int get exactTotalCount => exactRoleCounts.values.fold(0, (a, b) => a + b);

  List<Player> players = [];
  Phase phase = Phase.setup;

  /// Índices dos jogadores que agem na fase atual, em ordem.
  List<int> order = [];
  int turn = 0;

  /// true = tela de "passe o celular" (esconde informação).
  bool covered = true;

  final Map<int, int> nightPicks = {};
  final Map<int, (int, int)> peritoPicks = {};
  final Map<int, int> votes = {};
  final Map<int, int> voteWeight = {};

  /// Avisos privados, entregues no turno de votação do jogador.
  final Map<int, String> notes = {};

  /// Silenciados pelo chantagista (só valem no dia seguinte).
  final Set<int> silenced = {};

  /// Envenenados (morrem na próxima noite, salvo antídoto do médico ou cadeia).
  final Set<int> poisoned = {};

  /// Encharcados com gasolina pelo incendiário.
  final Set<int> doused = {};

  /// Preso pelo policial (vale para a próxima noite).
  int? jailed;

  // Regras de equilíbrio / habilidades noturnas especiais.
  int? medicLast;
  bool medicSelfUsed = false;
  int? falsificadorLast;
  int? bullyLast;
  int? sabotageActor;
  int? igniteActor;

  /// Parentes do herdeiro.
  List<int> family = [];

  /// Alvo do caçador de cabeças.
  int? headhunterTarget;

  /// Jogador observado pelo camaleão.
  int? doppelTarget;

  /// Nomes e perfis da última partida (preservados ao reiniciar).
  List<String> lastNames = [];
  List<PlayerProfile> lastProfiles = [];

  /// Testemunha que olhou na noite atual (só avisada aos vilões se sobreviver).
  int? witnessRevealed;

  /// Vingador aguardando o tiro final antes da próxima fase.
  int? pendingRevenge;
  Phase? _afterRevenge;

  /// Registros para o Médium.
  final Map<int, List<String>> lastNightVisitors = {};
  final Map<int, String> lastVoteOf = {};
  final Map<int, String> deathCause = {};

  /// Diário da mansão com todos os relatórios de amanhecer e vereditos.
  List<String> history = [];

  String? privateResult;
  String report = '';
  String? winner;
  int day = 1;

  Player get current =>
      phase == Phase.revenge && pendingRevenge != null
          ? players[pendingRevenge!]
          : players[order[turn]];

  List<Player> get alive => players.where((p) => p.alive).toList();
  bool get meJailed => phase == Phase.night && jailed == order[turn];

  int get aliveDousedCount =>
      doused.where((i) => i < players.length && players[i].alive).length;

  /// O corno se vê como civil.
  Role displayRole(Player p) => p.role == Role.corno ? Role.civil : p.role;

  String? get cornoName =>
      players.where((p) => p.role == Role.corno).firstOrNull?.name;

  List<String> get familyNames => [for (final i in family) players[i].name];

  String? get headhunterTargetName =>
      headhunterTarget != null ? players[headhunterTarget!].name : null;

  List<String> confidenteNamesFor(Player me) => players
      .where((p) => p.role == Role.confidente && p != me)
      .map((p) => p.name)
      .toList();

  static const _helpers = [
    Role.cumplice,
    Role.chantagista,
    Role.envenenador,
    Role.falsificador,
    Role.limpador,
    Role.sabotador,
    Role.infiltrado,
  ];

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
    Role.perito,
    Role.fofoqueira,
    Role.vingador,
    Role.medium,
  ];

  static const _neutralPool = [
    Role.herdeiro,
    Role.bodeExpiatorio,
    Role.cacadorCabecas,
    Role.incendiario,
    Role.maniaco,
    Role.camaleao,
  ];

  void toggleSound() {
    sound.muted = !sound.muted;
    notifyListeners();
  }

  void setRandomRolesMode(bool random) {
    randomRolesMode = random;
    notifyListeners();
  }

  void setExactRoleCount(Role role, int count) {
    if (count <= 0) {
      exactRoleCounts.remove(role);
    } else {
      exactRoleCounts[role] = count;
    }
    notifyListeners();
  }

  void setRoleEnabled(Role role, bool enabled) {
    if (role == Role.assassino || role == Role.civil) return;
    if (enabled) {
      enabledRoles.add(role);
    } else {
      enabledRoles.remove(role);
    }
    notifyListeners();
  }

  void applyDeckPreset(Set<Role> roles) {
    enabledRoles = {...roles, Role.assassino, Role.civil};
    notifyListeners();
  }

  List<Role> _buildRoles(int n) {
    if (!randomRolesMode) {
      final manual = <Role>[];
      exactRoleCounts.forEach((role, count) {
        for (var i = 0; i < count; i++) {
          manual.add(role);
        }
      });
      if (!manual.contains(Role.assassino)) manual.add(Role.assassino);
      while (manual.length < n) {
        manual.add(Role.civil);
      }
      if (manual.length > n) manual.removeRange(n, manual.length);
      manual.shuffle(_rng);
      return manual;
    }

    final nVil = n <= 5
        ? 1
        : n <= 8
            ? 2
            : n <= 12
                ? 3
                : 4;

    final allowedHelpers = _helpers.where(enabledRoles.contains).toList()
      ..shuffle(_rng);
    final roles = <Role>[Role.assassino];
    roles.addAll(allowedHelpers.take(nVil - 1));

    if (enabledRoles.contains(Role.detetive) && roles.length < n - 1) {
      roles.add(Role.detetive);
    }
    if (enabledRoles.contains(Role.medico) && roles.length < n - 1) {
      roles.add(Role.medico);
    }

    var specials = n - roles.length - 1; // sempre sobra pelo menos 1 civil

    // Sorteia neutros respeitando tamanho mínimo e baralho personalizado.
    final eligibleNeutrals = _neutralPool
        .where(enabledRoles.contains)
        .where((r) => switch (r) {
              Role.bodeExpiatorio => n >= 5,
              Role.cacadorCabecas => n >= 6,
              Role.herdeiro || Role.camaleao => n >= 7,
              Role.incendiario || Role.maniaco => n >= 8,
              _ => false,
            })
        .toList()
      ..shuffle(_rng);
    final maxNeutrals = n < 5 ? 0 : (n <= 9 ? 1 : 2);
    final neutralCount = min(maxNeutrals, min(eligibleNeutrals.length, max(0, specials)));
    roles.addAll(eligibleNeutrals.take(neutralCount));
    specials -= neutralCount;

    // Par de Confidentes pode entrar em mesas grandes (9+ jogadores).
    if (n >= 9 &&
        enabledRoles.contains(Role.confidente) &&
        specials >= 2 &&
        _rng.nextBool()) {
      roles.addAll([Role.confidente, Role.confidente]);
      specials -= 2;
    }

    final innPool = _innocentPool.where(enabledRoles.contains).toList()
      ..shuffle(_rng);
    roles.addAll(innPool.take(max(0, specials)));
    while (roles.length < n) {
      roles.add(Role.civil);
    }
    roles.shuffle(_rng);
    return roles;
  }

  void start(List<String> names, {List<PlayerProfile>? profiles}) {
    final n = names.length;
    final roles = _buildRoles(n);

    players = [
      for (var i = 0; i < n; i++)
        Player(
          names[i],
          roles[i],
          avatarEmoji: profiles?[i].emoji,
          avatarColor: profiles?[i].colorValue,
          photoPath: profiles?[i].photoPath,
        ),
    ];

    family = [];
    final h = players.indexWhere((p) => p.role == Role.herdeiro);
    if (h >= 0) {
      final others = [
        for (var i = 0; i < n; i++)
          if (i != h) i
      ]..shuffle(_rng);
      family = others.take(2).toList();
    }

    headhunterTarget = null;
    final hh = players.indexWhere((p) => p.role == Role.cacadorCabecas);
    if (hh >= 0) {
      final candidates = [
        for (var i = 0; i < n; i++)
          if (i != hh && players[i].role.inocente) i
      ]..shuffle(_rng);
      if (candidates.isNotEmpty) {
        headhunterTarget = candidates.first;
      } else {
        players[hh].role = Role.bodeExpiatorio;
      }
    }

    lastNames = List.unmodifiable(names);
    lastProfiles = profiles != null
        ? [for (final p in profiles) p.copy()]
        : [for (final name in names) PlayerProfile(name)];
    day = 1;
    winner = null;
    nightPicks.clear();
    peritoPicks.clear();
    votes.clear();
    voteWeight.clear();
    notes.clear();
    silenced.clear();
    poisoned.clear();
    doused.clear();
    lastNightVisitors.clear();
    lastVoteOf.clear();
    deathCause.clear();
    history.clear();
    jailed = null;
    medicLast = null;
    medicSelfUsed = false;
    falsificadorLast = null;
    bullyLast = null;
    sabotageActor = null;
    igniteActor = null;
    doppelTarget = null;
    witnessRevealed = null;
    pendingRevenge = null;
    _afterRevenge = null;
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
      peritoPicks.clear();
      witnessRevealed = null;
      sabotageActor = null;
      igniteActor = null;
      sound.play('night.wav');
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
        Role.falsificador ||
        Role.detetive ||
        Role.medico ||
        Role.seguranca ||
        Role.vigia ||
        Role.esposa ||
        Role.perito ||
        Role.fofoqueira ||
        Role.incendiario ||
        Role.maniaco =>
          true,
        Role.jornalista ||
        Role.testemunha ||
        Role.limpador ||
        Role.sabotador ||
        Role.camaleao =>
          !p.usedAbility,
        Role.medium => players.any((x) => !x.alive),
        Role.cumplice ||
        Role.infiltrado ||
        Role.juiz ||
        Role.policial ||
        Role.corno ||
        Role.valentao ||
        Role.vingador ||
        Role.confidente ||
        Role.herdeiro ||
        Role.bodeExpiatorio ||
        Role.cacadorCabecas ||
        Role.civil =>
          false,
      };

  /// Alvos possíveis para a ação noturna de [me].
  List<Player> nightOptions(Player me) {
    if (me.role == Role.medium) {
      return players.where((p) => !p.alive).toList();
    }
    final myIdx = players.indexOf(me);
    return alive.where((p) {
      final i = players.indexOf(p);
      if (me.role == Role.medico) {
        if (i == medicLast) return false;
        if (i == myIdx && medicSelfUsed) return false;
        return true;
      }
      if (me.role == Role.falsificador) {
        if (i == myIdx || i == falsificadorLast) return false;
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
    if (me.role == Role.falsificador) {
      falsificadorLast = target;
    }
    if (me.role == Role.jornalista || me.role == Role.limpador) {
      me.usedAbility = true;
    }
    if (me.role == Role.camaleao) {
      me.usedAbility = true;
      doppelTarget = target;
    }
    nextTurn();
  }

  /// Perito: escolhe 2 jogadores distintos para comparar times.
  void pickNightPair(int first, int second) {
    final idx = order[turn];
    peritoPicks[idx] = (first, second);
    nextTurn();
  }

  /// Sabotador: causa um apagão nesta noite.
  void sabotageAct() {
    final idx = order[turn];
    players[idx].usedAbility = true;
    sabotageActor = idx;
    nextTurn();
  }

  /// Incendiário: acende o fósforo e queima todos os jogadores encharcados.
  void igniteAct() {
    igniteActor = order[turn];
    nextTurn();
  }

  void skipNight() => nextTurn();

  /// Testemunha assustada: recebe uma pista, e se sobreviver os vilões descobrem quem ela é.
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
    lastVoteOf[idx] = players[target].name;
    if (weight > 1) players[idx].usedAbility = true;
    nextTurn();
  }

  /// Policial: no lugar do voto, prende alguém para a próxima noite.
  void arrest(int target) {
    players[order[turn]].usedAbility = true;
    jailed = target;
    nextTurn();
  }

  /// Vingador: tiro final após morrer.
  void revengePick(int? target) {
    final next = _afterRevenge ?? Phase.vote;
    final revIdx = pendingRevenge;
    pendingRevenge = null;
    _afterRevenge = null;

    if (target != null && players[target].alive) {
      final victim = players[target];
      victim.alive = false;
      deathCause[target] = 'revenge';
      final shooter = revIdx != null ? players[revIdx].name : 'O vingador';
      final line = '🎯 $shooter levou ${victim.name} junto antes de cair! '
          'Era: ${victim.role.nome}.';
      report = '$report\n\n$line';
      if (history.isNotEmpty) {
        history[history.length - 1] = '${history.last}\n\n$line';
      } else {
        history.add('Vingança\n$line');
      }
      _promoteInfiltrators();
      _processHeadhunterFallback();
      _processCamaleao();
    }

    _after(next);
  }

  void continueFromReport() {
    if (pendingRevenge != null) {
      phase = Phase.revenge;
      covered = true;
      privateResult = null;
      notifyListeners();
      return;
    }
    if (phase == Phase.dawn) {
      _begin(Phase.vote);
    } else if (phase == Phase.voteResult) {
      _begin(Phase.night);
    }
  }

  String _alignment(Player p) {
    if (p.role.vilao) return 'vilao';
    if (p.role.inocente) return 'inocente';
    return 'neutro_${p.role.name}';
  }

  List<String> _visitorsTo(int target, {int? exclude}) {
    final names = <String>{};
    nightPicks.forEach((actor, t) {
      if (t == target && actor != exclude) {
        names.add(players[actor].name);
      }
    });
    peritoPicks.forEach((actor, pair) {
      if ((pair.$1 == target || pair.$2 == target) && actor != exclude) {
        names.add(players[actor].name);
      }
    });
    final sorted = names.toList()..sort();
    return sorted;
  }

  void _promoteInfiltrators() {
    final hasAssassin = alive.any((p) => p.role == Role.assassino);
    if (hasAssassin) return;
    final infIdx = players.indexWhere((p) => p.alive && p.role == Role.infiltrado);
    if (infIdx < 0) return;
    players[infIdx].role = Role.assassino;
    _addNote(
      infIdx,
      '🕶️ O assassino caiu! Você assumiu o lugar dele e agora elimina um morador por noite.',
    );
  }

  void _processHeadhunterFallback() {
    final t = headhunterTarget;
    if (t == null || players[t].alive) return;
    headhunterTarget = null;
    final hh = players.indexWhere((p) => p.alive && p.role == Role.cacadorCabecas);
    if (hh < 0) return;
    players[hh].role = Role.bodeExpiatorio;
    _addNote(
      hh,
      '🏷️ Seu alvo morreu fora da votação! Agora você virou Bode expiatório: vença sendo preso na votação.',
    );
  }

  void _processCamaleao() {
    final t = doppelTarget;
    if (t == null || players[t].alive) return;
    final camIdx = players.indexWhere((p) => p.alive && p.role == Role.camaleao);
    doppelTarget = null;
    if (camIdx < 0) return;
    final newRole = players[t].role;
    players[camIdx].role = newRole;
    players[camIdx].usedAbility = false;
    var extra = '';
    if (newRole == Role.herdeiro) {
      final others = [
        for (var i = 0; i < players.length; i++)
          if (i != camIdx && players[i].alive) i
      ]..shuffle(_rng);
      if (others.length >= 2) {
        family = others.take(2).toList();
        extra = ' Seus novos parentes: ${familyNames.join(' e ')}.';
      } else {
        players[camIdx].role = Role.civil;
        extra = ' Sem parentes suficientes, você virou Civil.';
      }
    } else if (newRole == Role.cacadorCabecas) {
      final candidates = [
        for (var i = 0; i < players.length; i++)
          if (i != camIdx && players[i].alive && players[i].role.inocente) i
      ]..shuffle(_rng);
      if (candidates.isNotEmpty) {
        headhunterTarget = candidates.first;
        extra = ' Seu novo alvo: ${players[headhunterTarget!].name}.';
      } else {
        players[camIdx].role = Role.bodeExpiatorio;
        extra = ' Sem alvo inocente, você virou Bode expiatório.';
      }
    }
    _addNote(
      camIdx,
      '🦎 ${players[t].name} morreu! Você assumiu secretamente o papel de ${players[camIdx].role.nome}.$extra',
    );
  }

  void _resolveNight() {
    int? kill,
        maniacKill,
        save,
        guard,
        guardian,
        silence,
        news,
        watch,
        watcher,
        poison,
        frame,
        clean,
        detectiveActor,
        detectiveTarget,
        gossipActor,
        gossipTarget,
        mediumActor,
        mediumTarget,
        douseTarget;
    final visits = <int, int>{}; // esposa -> anfitrião

    nightPicks.forEach((actor, t) {
      switch (players[actor].role) {
        case Role.assassino:
          kill ??= t;
        case Role.maniaco:
          maniacKill ??= t;
        case Role.medico:
          save = t;
        case Role.seguranca:
          guard = t;
          guardian = actor;
        case Role.chantagista:
          silence = t;
        case Role.envenenador:
          poison = t;
        case Role.falsificador:
          frame = t;
        case Role.limpador:
          clean = t;
        case Role.jornalista:
          news = t;
        case Role.vigia:
          watch = t;
          watcher = actor;
        case Role.esposa:
          visits[actor] = t;
        case Role.detetive:
          detectiveActor = actor;
          detectiveTarget = t;
        case Role.fofoqueira:
          gossipActor = actor;
          gossipTarget = t;
        case Role.medium:
          mediumActor = actor;
          mediumTarget = t;
        case Role.incendiario:
          douseTarget = t;
        default:
          break;
      }
    });

    final blackout = sabotageActor != null;
    if (save == null) medicLast = null;
    if (frame == null) falsificadorLast = null;

    final deaths = <String>[];
    final extras = <String>[];
    final diedTonight = <int>{};

    String roleLabel(int idx) =>
        clean == idx ? '??? (evidências apagadas)' : players[idx].role.nome;

    void killPlayer(int idx, String message) {
      if (!players[idx].alive) return;
      players[idx].alive = false;
      diedTonight.add(idx);
      deathCause[idx] = 'night';
      deaths.add(message);
    }

    void resolveDirectAttack(int? target, String causeText) {
      final k = target;
      final g = guardian;
      if (k == null ||
          !players[k].alive ||
          k == jailed ||
          visits.containsKey(k) ||
          save == k) {
        return;
      }
      final victim = players[k];
      if (guard == k && g != null && players[g].alive) {
        killPlayer(
          g,
          '🛡️ ${players[g].name} se sacrificou para proteger ${victim.name}! '
          'Era: ${roleLabel(g)}.',
        );
      } else if (victim.role == Role.valentao && bullyLast != day - 1) {
        bullyLast = day;
        _addNote(
          k,
          '💪 Alguém tentou te matar esta noite e você resistiu! '
          'Se tentarem de novo na próxima noite, você morre.',
        );
      } else {
        killPlayer(
          k,
          '$causeText ${victim.name} foi encontrado sem vida na mansão. '
          'Era: ${roleLabel(k)}.',
        );
        visits.forEach((e, h) {
          if (h == k && players[e].alive) {
            killPlayer(
              e,
              '💔 ${players[e].name} foi encontrada sem vida. '
              'Era: ${roleLabel(e)}.',
            );
          }
        });
      }
    }

    // 1) Veneno da noite anterior (o antídoto é a proteção do médico; a cadeia adia o efeito).
    final stillPoisoned = <int>{};
    for (final p in poisoned.toList()) {
      if (!players[p].alive) continue;
      if (save == p) continue;
      if (p == jailed) {
        stillPoisoned.add(p);
        continue;
      }
      killPlayer(
        p,
        '🧪 ${players[p].name} morreu envenenado(a). Era: ${roleLabel(p)}.',
      );
    }
    poisoned
      ..clear()
      ..addAll(stillPoisoned);

    // 2) Esposa infiel que dormiu com o assassino ou maníaco.
    visits.forEach((e, h) {
      if (players[e].alive &&
          (players[h].role == Role.assassino || players[h].role == Role.maniaco)) {
        killPlayer(
          e,
          '💔 ${players[e].name} foi encontrada sem vida. Era: ${roleLabel(e)}.',
        );
      }
    });

    // 3) Ataques noturnos diretos (Assassino e Maníaco).
    resolveDirectAttack(kill, '🔪');
    resolveDirectAttack(maniacKill, '🪓');

    // 4) Incendiário: acender o fósforo ou encharcar.
    if (igniteActor != null) {
      final stillDoused = <int>{};
      var burned = 0;
      for (final d in doused.toList()) {
        if (!players[d].alive) continue;
        if (save == d) continue; // médico salva das chamas
        if (d == jailed) {
          stillDoused.add(d);
          continue;
        }
        burned++;
        killPlayer(
          d,
          '🔥 ${players[d].name} morreu em um incêndio misterioso! '
          'Era: ${roleLabel(d)}.',
        );
      }
      doused
        ..clear()
        ..addAll(stillDoused);
      if (burned == 0) {
        extras.add('🔥 Houve cheiro de gasolina, mas ninguém foi queimado.');
      }
    } else if (douseTarget != null &&
        players[douseTarget!].alive &&
        douseTarget != jailed) {
      doused.add(douseTarget!);
    }

    if (deaths.isEmpty) deaths.add('Noite tranquila. Ninguém morreu.');

    // Guarda visitantes de quem morreu esta noite (para o Médium).
    for (final idx in diedTonight) {
      lastNightVisitors[idx] = _visitorsTo(idx, exclude: idx);
    }

    // 5) Promoções e transformações.
    _promoteInfiltrators();
    _processHeadhunterFallback();
    _processCamaleao();

    // 6) Testemunha assustada: só denuncia seu nome se sobreviver à noite.
    final activeWitness = witnessRevealed;
    if (activeWitness != null && players[activeWitness].alive) {
      final wName = players[activeWitness].name;
      for (var i = 0; i < players.length; i++) {
        if (players[i].alive && players[i].role.vilao) {
          _addNote(i, '😨 A testemunha assustada é $wName!');
        }
      }
    }
    witnessRevealed = null;

    // 7) Pistas investigativas (todas bloqueadas se houver apagão do Sabotador).
    if (blackout) {
      extras.add(
        '💡 Houve um apagão na mansão esta noite! Investigadores não obtiveram pistas.',
      );
      const msg = '💡 Houve um apagão! Você não conseguiu obter pistas esta noite.';
      for (final a in [
        detectiveActor,
        watcher,
        gossipActor,
        mediumActor,
        ...peritoPicks.keys,
      ]) {
        if (a != null && players[a].alive) _addNote(a, msg);
      }
    } else {
      // Detetive (afetado pelo Falsificador)
      if (detectiveActor != null &&
          detectiveTarget != null &&
          players[detectiveActor!].alive) {
        final t = players[detectiveTarget!];
        final suspeito = t.role == Role.assassino || frame == detectiveTarget;
        _addNote(
          detectiveActor!,
          suspeito
              ? '🕵️ ${t.name} é SUSPEITO!'
              : '🕵️ ${t.name} parece inocente.',
        );
      }

      // Vigia
      if (watch != null && watcher != null && players[watcher!].alive) {
        final visitors = _visitorsTo(watch!, exclude: watcher);
        _addNote(
          watcher!,
          visitors.isEmpty
              ? '🔭 Ninguém visitou ${players[watch!].name} esta noite.'
              : '🔭 Visitaram ${players[watch!].name} esta noite: ${visitors.join(', ')}.',
        );
      }

      // Perito
      peritoPicks.forEach((actor, pair) {
        if (!players[actor].alive) return;
        final a = players[pair.$1];
        final b = players[pair.$2];
        final same = _alignment(a) == _alignment(b);
        _addNote(
          actor,
          same
              ? '🧬 ${a.name} e ${b.name} são do MESMO TIME.'
              : '🧬 ${a.name} e ${b.name} são de TIMES DIFERENTES.',
        );
      });

      // Fofoqueira
      if (gossipActor != null &&
          gossipTarget != null &&
          players[gossipActor!].alive) {
        final gt = gossipTarget!;
        final leftHome = nightPicks.containsKey(gt) ||
            peritoPicks.containsKey(gt) ||
            sabotageActor == gt ||
            igniteActor == gt ||
            activeWitness == gt;
        _addNote(
          gossipActor!,
          leftHome
              ? '🗣️ ${players[gt].name} saiu de casa esta noite!'
              : '🗣️ ${players[gt].name} ficou dormindo em casa.',
        );
      }

      // Médium
      if (mediumActor != null &&
          mediumTarget != null &&
          players[mediumActor!].alive) {
        final mt = mediumTarget!;
        final cause = deathCause[mt];
        if (cause == 'vote') {
          final voted = lastVoteOf[mt];
          _addNote(
            mediumActor!,
            voted != null
                ? '🔮 ${players[mt].name} morreu preso pela votação. Seu último voto foi em $voted.'
                : '🔮 ${players[mt].name} morreu preso pela votação sem deixar votos.',
          );
        } else {
          final vis = lastNightVisitors[mt] ?? const [];
          _addNote(
            mediumActor!,
            vis.isEmpty
                ? '🔮 Na noite em que ${players[mt].name} morreu, ninguém visitou sua casa.'
                : '🔮 Visitaram ${players[mt].name} na noite da morte: ${vis.join(', ')}.',
          );
        }
      }
    }

    // 8) Novo envenenamento.
    final po = poison;
    if (po != null && players[po].alive && po != jailed) {
      poisoned.add(po);
      _addNote(
        po,
        '🧪 Você foi envenenado! Morrerá na próxima noite, '
        'a menos que o médico te proteja. Avise-o!',
      );
    }

    // 9) Chantagista (a cadeia também protege contra ameaça).
    silenced.clear();
    final s = silence;
    if (s != null && players[s].alive && s != jailed) {
      silenced.add(s);
      extras.add('🤐 ${players[s].name} recebeu uma ameaça e ficará calado hoje.');
    }

    // 10) Jornalista.
    final nw = news;
    if (nw != null) {
      extras.add('📰 EXTRA! Uma matéria anônima revela: '
          '${players[nw].name} é ${players[nw].role.nome}.');
    }

    // 11) Cadeia.
    final j = jailed;
    if (j != null && players[j].alive) {
      extras.add('🚔 ${players[j].name} passou a noite na cadeia.');
    }
    jailed = null;

    // 12) Vingador caiu nesta noite?
    final revIdx = diedTonight
        .where((i) => players[i].role == Role.vingador)
        .firstOrNull;
    if (revIdx != null && alive.isNotEmpty) {
      pendingRevenge = revIdx;
      _afterRevenge = Phase.vote;
      extras.add('🎯 ${players[revIdx].name} caiu, mas ainda terá um último disparo!');
    }

    report = [...deaths, ...extras].join('\n\n');
    history.add('Noite $day\n$report');
    sound.play('dawn.wav');

    if (pendingRevenge != null) {
      phase = Phase.dawn;
      notifyListeners();
    } else {
      _after(Phase.dawn);
    }
  }

  void _resolveVote() {
    final tally = <int, int>{};
    votes.forEach((voter, t) {
      tally[t] = (tally[t] ?? 0) + (voteWeight[voter] ?? 1);
    });

    if (tally.isEmpty) {
      report = 'Ninguém votou. Ninguém foi preso.';
    } else {
      final maxVotes = tally.values.reduce((a, b) => a > b ? a : b);
      final top = tally.entries.where((e) => e.value == maxVotes).map((e) => e.key);
      if (top.length == 1) {
        final out = top.first;
        final p = players[out];
        p.alive = false;
        deathCause[out] = 'vote';
        if (jailed == out) jailed = null;
        report = '${p.name} foi preso pela maioria dos votos. Era: ${p.role.nome}.';

        if (p.role == Role.bodeExpiatorio) {
          winner = '🤡 ${p.name} (Bode expiatório) enganou a todos e venceu sozinho!';
        } else if (headhunterTarget == out) {
          final hh = players
              .where((x) => x.alive && x.role == Role.cacadorCabecas)
              .firstOrNull;
          if (hh != null) {
            winner = '🏷️ ${hh.name} (Caçador de cabeças) cumpriu seu objetivo e venceu sozinho!';
          }
        }

        if (winner == null) {
          _promoteInfiltrators();
          _processCamaleao();
          if (p.role == Role.vingador && alive.isNotEmpty) {
            pendingRevenge = out;
            _afterRevenge = Phase.night;
            report = '$report\n\n🎯 ${p.name} ainda terá um último disparo!';
          }
        }
      } else {
        report = 'Empate! Ninguém foi preso.';
      }
    }
    silenced.clear();
    history.add('Dia $day · Veredito\n$report');
    sound.play('verdict.wav');
    day++;

    if (pendingRevenge != null && winner == null) {
      phase = Phase.voteResult;
      notifyListeners();
    } else {
      _after(Phase.voteResult);
    }
  }

  void _after(Phase next) {
    if (winner != null) {
      phase = Phase.end;
      notifyListeners();
      return;
    }

    final hasVillainKiller = alive.any((p) =>
        p.role == Role.assassino ||
        p.role == Role.envenenador ||
        p.role == Role.infiltrado);
    final hasManiaco = alive.any((p) => p.role == Role.maniaco);
    final hasIncendiario = alive.any((p) => p.role == Role.incendiario);
    final v = alive.where((p) => p.role.vilao).length;
    final nonVillains = alive.length - v;

    String? normal;
    if (alive.isEmpty) {
      normal = 'Todos morreram! Não houve sobreviventes.';
    } else if (alive.length == 1 && hasManiaco) {
      normal = '🪓 O Maníaco eliminou todos e venceu sozinho!';
    } else if (alive.length == 1 && hasIncendiario) {
      normal = '🔥 O Incendiário queimou a mansão e venceu sozinho!';
    } else if (!hasVillainKiller && !hasManiaco && !hasIncendiario) {
      normal = 'Os inocentes venceram!';
    } else if (v >= nonVillains && !hasManiaco && !hasIncendiario) {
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

  @override
  void dispose() {
    sound.dispose();
    super.dispose();
  }
}
