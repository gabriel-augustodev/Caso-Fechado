import 'package:flutter/material.dart';
import '../game/engine.dart';
import '../game/models.dart';
import 'widgets.dart';

class GameRoot extends StatelessWidget {
  final GameEngine engine;
  const GameRoot({super.key, required this.engine});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final e = engine;
        final dia = e.phase == Phase.dawn ||
            e.phase == Phase.vote ||
            e.phase == Phase.voteResult;

        final body = switch (e.phase) {
          Phase.setup => _Setup(engine: e),
          Phase.reveal => _reveal(e),
          Phase.night => _night(e),
          Phase.vote => _vote(e),
          Phase.dawn || Phase.voteResult => _report(e),
          Phase.end => _end(e),
        };

        final key =
            '${e.phase.name}-${e.day}-${e.turn}-${e.covered}-${e.privateResult != null}';

        return Scaffold(
          body: GameBackground(
            night: !dia,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, if (current != null) current],
                  ),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(key: ValueKey(key), child: body),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------- Seletor de alvo ----------

class _Picker extends StatefulWidget {
  final String emoji, title, subtitle, confirmLabel;
  final Color color;
  final List<Player> options;
  final void Function(Player) onPick;
  final VoidCallback? onSkip;
  final String skipLabel;
  final String? altLabel;
  final void Function(Player)? onAlt;

  const _Picker({
    this.onSkip,
    this.skipLabel = 'Pular',
    this.altLabel,
    this.onAlt,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.color,
    required this.options,
    required this.onPick,
  });

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  Player? _sel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Panel(
          child: Row(
            children: [
              PlayerAvatar(name: widget.title, emoji: widget.emoji, cor: widget.color, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title.toUpperCase(), style: titulo(20)),
                    const SizedBox(height: 2),
                    Text(widget.subtitle,
                        style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.85,
            children: [
              for (final p in widget.options)
                GestureDetector(
                  onTap: () => setState(() => _sel = p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _sel == p
                          ? const Color(0x55FFFFFF)
                          : const Color(0x33000000),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _sel == p ? widget.color : const Color(0x22FFFFFF),
                        width: 3,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedScale(
                          scale: _sel == p ? 1.15 : 1,
                          duration: const Duration(milliseconds: 150),
                          child: PlayerAvatar(name: p.name, size: 60),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ChunkyButton(
          label: widget.confirmLabel,
          color: widget.color,
          expand: true,
          onPressed: _sel == null ? null : () => widget.onPick(_sel!),
        ),
        if (widget.altLabel != null && widget.onAlt != null)
          ChunkyButton(
            label: widget.altLabel!,
            color: Cores.azul,
            expand: true,
            onPressed: _sel == null ? null : () => widget.onAlt!(_sel!),
          ),
        if (widget.onSkip != null)
          ChunkyButton(
            label: widget.skipLabel,
            color: const Color(0xFF64748B),
            expand: true,
            onPressed: widget.onSkip,
          ),
      ],
    );
  }
}

Widget _handoff(Player me, String button, VoidCallback onTap) {
  return Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      PopIn(child: PlayerAvatar(name: me.name, size: 120)),
      const SizedBox(height: 24),
      const Text('Passe o celular para',
          style: TextStyle(fontSize: 18, color: Colors.white70)),
      const SizedBox(height: 6),
      Text(me.name, style: titulo(40), textAlign: TextAlign.center),
      const SizedBox(height: 32),
      ChunkyButton(label: button, onPressed: onTap, expand: true),
    ],
  );
}

Widget _simplePanel(String emoji, String title, String text, VoidCallback onContinue) {
  return Center(
    child: PopIn(
      child: Panel(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(title, style: titulo(22), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.white70)),
            const SizedBox(height: 24),
            ChunkyButton(label: 'Continuar', expand: true, onPressed: onContinue),
          ],
        ),
      ),
    ),
  );
}

// ---------- Telas ----------

class _Setup extends StatefulWidget {
  final GameEngine engine;
  const _Setup({required this.engine});

  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  final _controllers = List.generate(
      5, (i) => TextEditingController(text: 'Jogador ${i + 1}'));

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _start() {
    final names = _controllers
        .map((c) => c.text.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (names.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('São necessários pelo menos 4 jogadores.')),
      );
      return;
    }
    widget.engine.start(names);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('🔍', style: TextStyle(fontSize: 56)),
        Text('CASO FECHADO', style: titulo(34)),
        const SizedBox(height: 4),
        const Text(
          'Um assassino está à solta na mansão...',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(12),
            child: ListView.separated(
              itemCount: _controllers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => Row(
                children: [
                  PlayerAvatar(name: _controllers[i].text, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _controllers[i],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0x33FFFFFF),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            ChunkyButton(
              label: '−',
              color: Cores.azul,
              padH: 18,
              onPressed: _controllers.length > 4
                  ? () => setState(() => _controllers.removeLast().dispose())
                  : null,
            ),
            const SizedBox(width: 8),
            ChunkyButton(
              label: '+',
              color: Cores.azul,
              padH: 18,
              onPressed: _controllers.length < 16
                  ? () => setState(() => _controllers.add(TextEditingController(
                      text: 'Jogador ${_controllers.length + 1}')))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ChunkyButton(
                label: 'JOGAR',
                expand: true,
                onPressed: _start,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Widget _reveal(GameEngine e) {
  final me = e.current;
  if (e.covered) {
    return _handoff(me, 'Sou ${me.name}, ver meu papel', e.uncover);
  }
  final r = e.displayRole(me);
  final aliados = me.role.vilao
      ? e.players.where((p) => p.role.vilao && p != me).map((p) => p.name).toList()
      : <String>[];
  final parentes = me.role == Role.herdeiro ? e.familyNames : <String>[];
  final corno = me.role == Role.corno ? null : e.cornoName;

  return Center(
    child: SingleChildScrollView(
      child: PopIn(
        child: Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerAvatar(name: r.nome, emoji: r.emoji, cor: r.cor, size: 110),
              const SizedBox(height: 16),
              Text(r.nome.toUpperCase(),
                  style: titulo(28), textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: r.cor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  r.time,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 14),
              Text(r.descricao,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, height: 1.3)),
              if (aliados.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Seus aliados: ${aliados.join(', ')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
              if (parentes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Seus parentes: ${parentes.join(' e ')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
              if (corno != null) ...[
                const SizedBox(height: 12),
                Text('🦌 Todos na mansão sabem: $corno é o corno!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
              const SizedBox(height: 24),
              ChunkyButton(label: 'Entendi', expand: true, onPressed: e.nextTurn),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _night(GameEngine e) {
  final me = e.current;
  if (e.covered) {
    return _handoff(me, 'Sou ${me.name}', e.uncover);
  }
  if (e.privateResult != null) {
    final suspeito = e.privateResult!.contains('SUSPEITO');
    return _resultPanel(e.privateResult!, suspeito, e.nextTurn);
  }
  if (e.meJailed) {
    return _simplePanel('🚔', 'NA CADEIA',
        'Você passou a noite preso e não pôde agir.', e.nextTurn);
  }
  if (me.role == Role.testemunha && !me.usedAbility) {
    return Center(
      child: PopIn(
        child: Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('😨', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 8),
              Text('TESTEMUNHA ASSUSTADA',
                  style: titulo(20), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              const Text(
                'Você viu algo suspeito. Olhar de perto dá uma pista sobre o '
                'assassino, mas os vilões vão descobrir quem você é.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.3),
              ),
              const SizedBox(height: 24),
              ChunkyButton(
                  label: 'Arriscar-se e olhar',
                  color: Cores.azul,
                  expand: true,
                  onPressed: e.witnessAct),
              ChunkyButton(
                  label: 'Ficar escondida',
                  color: const Color(0xFF64748B),
                  expand: true,
                  onPressed: e.skipNight),
            ],
          ),
        ),
      ),
    );
  }
  if (!e.hasNightAction(me)) {
    return _simplePanel('😴', 'VOCÊ DORME', 'Nada a fazer esta noite.', e.nextTurn);
  }
  final canSkip = me.role == Role.jornalista || me.role == Role.esposa;
  return _Picker(
    emoji: me.role.emoji,
    title: me.role.nome,
    subtitle: 'Noite ${e.day} · ${me.role.dica}',
    confirmLabel: 'Confirmar',
    color: me.role.cor,
    options: e.nightOptions(me),
    onPick: (p) => e.pickNight(e.players.indexOf(p)),
    onSkip: canSkip ? e.skipNight : null,
    skipLabel: me.role == Role.esposa ? 'Ficar em casa' : 'Guardar o furo',
  );
}

Widget _resultPanel(String text, bool suspeito, VoidCallback onContinue) {
  return Center(
    child: PopIn(
      child: Panel(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔎', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: titulo(24, cor: suspeito ? Cores.vermelho : Cores.verde),
            ),
            const SizedBox(height: 24),
            ChunkyButton(label: 'Continuar', expand: true, onPressed: onContinue),
          ],
        ),
      ),
    ),
  );
}

Widget _vote(GameEngine e) {
  final me = e.current;
  if (e.covered) {
    return _handoff(me, 'Sou ${me.name}, votar', e.uncover);
  }
  if (e.privateResult != null) {
    return Center(
      child: PopIn(
        child: Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📋', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 8),
              Text('RELATÓRIO PRIVADO', style: titulo(22)),
              const SizedBox(height: 12),
              Text(
                e.privateResult!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, height: 1.3),
              ),
              const SizedBox(height: 24),
              ChunkyButton(
                  label: 'Continuar', expand: true, onPressed: e.dismissNotice),
            ],
          ),
        ),
      ),
    );
  }

  final juiz = me.role == Role.juiz && !me.usedAbility;
  final policial = me.role == Role.policial && !me.usedAbility;
  return _Picker(
    emoji: '⚖️',
    title: 'Votação',
    subtitle: '${me.name}, quem deve ser preso?',
    confirmLabel: 'Votar',
    color: Cores.dourado,
    options: e.alive.where((p) => p != me).toList(),
    onPick: (p) => e.castVote(e.players.indexOf(p)),
    altLabel: juiz
        ? 'Voto duplo ⚖️ (1x)'
        : policial
            ? 'Prender 🚔 (1x, sem voto)'
            : null,
    onAlt: juiz
        ? (p) => e.castVote(e.players.indexOf(p), weight: 2)
        : policial
            ? (p) => e.arrest(e.players.indexOf(p))
            : null,
  );
}

Widget _report(GameEngine e) {
  final dawn = e.phase == Phase.dawn;
  return Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopIn(child: Text(dawn ? '🌅' : '⚖️', style: const TextStyle(fontSize: 80))),
          Text(dawn ? 'AMANHECE...' : 'VEREDITO', style: titulo(30)),
          const SizedBox(height: 16),
          Panel(
            child: Text(
              e.report,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final p in e.players)
                SizedBox(
                  width: 64,
                  child: Column(
                    children: [
                      PlayerAvatar(name: p.name, size: 52, alive: p.alive),
                      const SizedBox(height: 4),
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.alive ? Colors.white : Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          ChunkyButton(
            label: dawn ? 'Debater e votar' : 'Próxima noite',
            color: dawn ? Cores.azul : Cores.roxo,
            expand: true,
            onPressed: e.continueFromReport,
          ),
        ],
      ),
    ),
  );
}

Widget _end(GameEngine e) {
  return Column(
    children: [
      PopIn(child: const Text('🏆', style: TextStyle(fontSize: 80))),
      Text(e.winner!.toUpperCase(),
          textAlign: TextAlign.center, style: titulo(26)),
      const SizedBox(height: 16),
      Expanded(
        child: Panel(
          padding: const EdgeInsets.all(12),
          child: ListView.separated(
            itemCount: e.players.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final p = e.players[i];
              return Opacity(
                opacity: p.alive ? 1 : 0.55,
                child: Row(
                  children: [
                    PlayerAvatar(
                        name: p.name, emoji: p.role.emoji, cor: p.role.cor, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(p.role.nome,
                              style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    Text(p.alive ? '❤️' : '🪦', style: const TextStyle(fontSize: 22)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 14),
      ChunkyButton(label: 'Nova partida', expand: true, onPressed: e.reset),
    ],
  );
}
