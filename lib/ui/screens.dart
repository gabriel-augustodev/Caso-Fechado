import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/sound.dart';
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
          Phase.dawn || Phase.voteResult => _report(context, e),
          Phase.revenge => _revenge(e),
          Phase.end => _end(context, e),
        };

        final key =
            '${e.phase.name}-${e.day}-${e.turn}-${e.covered}-${e.privateResult != null}';

        return Scaffold(
          body: GameBackground(
            night: !dia,
            child: Stack(
              children: [
                SafeArea(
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
                Positioned(
                  top: 38,
                  left: 16,
                  child: IconButton(
                    tooltip: e.sound.muted ? 'Ativar som' : 'Silenciar som',
                    onPressed: e.toggleSound,
                    icon: Icon(
                      e.sound.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 28,
                      shadows: const [
                        Shadow(color: Color(0x99000000), offset: Offset(0, 2), blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ],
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
  final void Function(Player)? onPick;
  final void Function(List<Player>)? onPickMany;
  final int maxSelect;
  final VoidCallback? onSkip;
  final String skipLabel;
  final String? altLabel;
  final void Function(Player?)? onAlt;
  final bool allowZeroForAlt;

  const _Picker({
    this.onSkip,
    this.skipLabel = 'Pular',
    this.altLabel,
    this.onAlt,
    this.allowZeroForAlt = false,
    this.onPick,
    this.onPickMany,
    this.maxSelect = 1,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.color,
    required this.options,
  });

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final List<Player> _selected = [];

  void _toggle(Player p) {
    setState(() {
      if (_selected.contains(p)) {
        _selected.remove(p);
      } else if (widget.maxSelect == 1) {
        _selected
          ..clear()
          ..add(p);
      } else {
        if (_selected.length >= widget.maxSelect) _selected.removeAt(0);
        _selected.add(p);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ready = _selected.length == widget.maxSelect;
    final altEnabled = widget.allowZeroForAlt || _selected.isNotEmpty;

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
                  onTap: () => _toggle(p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _selected.contains(p)
                          ? const Color(0x55FFFFFF)
                          : const Color(0x33000000),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selected.contains(p) ? widget.color : const Color(0x22FFFFFF),
                        width: 3,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedScale(
                          scale: _selected.contains(p) ? 1.15 : 1,
                          duration: const Duration(milliseconds: 150),
                          child: PlayerAvatar(
                            name: p.name,
                            emoji: p.avatarEmoji,
                            cor: p.avatarColor != null ? Color(p.avatarColor!) : null,
                            photoPath: p.photoPath,
                            size: 60,
                          ),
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
          onPressed: !ready
              ? null
              : () {
                  if (widget.onPickMany != null) {
                    widget.onPickMany!(List.unmodifiable(_selected));
                  } else {
                    widget.onPick?.call(_selected.first);
                  }
                },
        ),
        if (widget.altLabel != null && widget.onAlt != null)
          ChunkyButton(
            label: widget.altLabel!,
            color: Cores.azul,
            expand: true,
            onPressed: !altEnabled
                ? null
                : () => widget.onAlt!(_selected.isEmpty ? null : _selected.first),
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
      PopIn(
        child: PlayerAvatar(
          name: me.name,
          emoji: me.avatarEmoji,
          cor: me.avatarColor != null ? Color(me.avatarColor!) : null,
          photoPath: me.photoPath,
          size: 120,
        ),
      ),
      const SizedBox(height: 24),
      const Text(
        'Passe o celular para',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          shadows: [Shadow(color: Color(0x99000000), offset: Offset(0, 2), blurRadius: 4)],
        ),
      ),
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
  late final List<TextEditingController> _controllers;
  late final List<PlayerProfile> _profiles;

  @override
  void initState() {
    super.initState();
    final savedProfiles = widget.engine.lastProfiles;
    if (savedProfiles.isNotEmpty) {
      _profiles = [for (final p in savedProfiles) p.copy()];
      _controllers = [for (final p in _profiles) TextEditingController(text: p.name)];
    } else {
      _profiles = List.generate(5, (i) => PlayerProfile('Jogador ${i + 1}'));
      _controllers = [for (final p in _profiles) TextEditingController(text: p.name)];
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _start() {
    final activeProfiles = <PlayerProfile>[];
    for (var i = 0; i < _controllers.length; i++) {
      final name = _controllers[i].text.trim();
      if (name.isEmpty) continue;
      _profiles[i].name = name;
      activeProfiles.add(_profiles[i].copy());
    }
    if (activeProfiles.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('São necessários pelo menos 4 jogadores.')),
      );
      return;
    }
    final seen = <String>{};
    final hasDuplicate = activeProfiles.any((p) => !seen.add(p.name.toLowerCase()));
    if (hasDuplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Existem nomes duplicados. Use nomes diferentes para cada jogador.'),
        ),
      );
      return;
    }
    widget.engine.start(
      [for (final p in activeProfiles) p.name],
      profiles: activeProfiles,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('🔍', style: TextStyle(fontSize: 48)),
        Text('CASO FECHADO', style: titulo(32)),
        const SizedBox(height: 4),
        const Text(
          'Toque no avatar para escolher foto, cor ou emoji',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => _showRolesGuide(context),
              icon: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 20),
              label: const Text(
                'Papéis',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _showDeckBuilder(context, widget.engine),
              icon: const Icon(Icons.style_rounded, color: Colors.white, size: 20),
              label: Text(
                'Baralho (${widget.engine.enabledRoles.length})',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(12),
            child: ListView.separated(
              itemCount: _controllers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final profile = _profiles[i];
                return Row(
                  children: [
                    GestureDetector(
                      onTap: () => _showAvatarEditor(
                        context,
                        profile,
                        () => setState(() {}),
                      ),
                      child: PlayerAvatar(
                        name: _controllers[i].text,
                        emoji: profile.emoji,
                        cor: profile.colorValue != null
                            ? Color(profile.colorValue!)
                            : null,
                        photoPath: profile.photoPath,
                        size: 46,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _controllers[i],
                        onChanged: (v) => setState(() => profile.name = v),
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
                );
              },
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
                  ? () => setState(() {
                        _controllers.removeLast().dispose();
                        _profiles.removeLast();
                      })
                  : null,
            ),
            const SizedBox(width: 8),
            ChunkyButton(
              label: '+',
              color: Cores.azul,
              padH: 18,
              onPressed: _controllers.length < 16
                  ? () => setState(() {
                        final name = 'Jogador ${_controllers.length + 1}';
                        _profiles.add(PlayerProfile(name));
                        _controllers.add(TextEditingController(text: name));
                      })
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
  final confidentes =
      me.role == Role.confidente ? e.confidenteNamesFor(me) : <String>[];
  final alvo =
      me.role == Role.cacadorCabecas ? e.headhunterTargetName : null;
  final corno = me.role == Role.corno ? null : e.cornoName;

  return Center(
    child: SingleChildScrollView(
      child: PopIn(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 420),
          child: Panel(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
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
                    if (confidentes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('🤝 Seu confidente: ${confidentes.join(', ')} (inocente)',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                    if (alvo != null) ...[
                      const SizedBox(height: 12),
                      Text('🏷️ Seu alvo na votação: $alvo',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                    if (corno != null) ...[
                      const SizedBox(height: 12),
                      Text('🦌 Todos na mansão sabem: $corno é o corno!',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                ChunkyButton(label: 'Entendi', expand: true, onPressed: e.nextTurn),
              ],
            ),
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
  if (me.role == Role.sabotador && !me.usedAbility) {
    return Center(
      child: PopIn(
        child: Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('💡', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 8),
              Text('SABOTADOR', style: titulo(20), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              const Text(
                'Você pode causar um apagão nesta noite: Detetive, Vigia, Perito, '
                'Fofoqueira e Médium ficarão sem pistas.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.3),
              ),
              const SizedBox(height: 24),
              ChunkyButton(
                label: 'Causar apagão',
                color: me.role.cor,
                expand: true,
                onPressed: e.sabotageAct,
              ),
              ChunkyButton(
                label: 'Guardar sabotagem',
                color: const Color(0xFF64748B),
                expand: true,
                onPressed: e.skipNight,
              ),
            ],
          ),
        ),
      ),
    );
  }
  if (!e.hasNightAction(me)) {
    final msg = me.role == Role.medium
        ? 'Ninguém morreu ainda para consultar.'
        : 'Nada a fazer esta noite.';
    return _simplePanel('😴', 'VOCÊ DORME', msg, e.nextTurn);
  }
  final options = e.nightOptions(me);
  if (options.isEmpty) {
    return _simplePanel('😴', 'VOCÊ DORME', 'Nenhum alvo disponível esta noite.', e.nextTurn);
  }
  if (me.role == Role.perito) {
    return _Picker(
      emoji: me.role.emoji,
      title: me.role.nome,
      subtitle: 'Noite ${e.day} · ${me.role.dica}',
      confirmLabel: 'Comparar times',
      color: me.role.cor,
      maxSelect: 2,
      options: options,
      onPickMany: (list) =>
          e.pickNightPair(e.players.indexOf(list[0]), e.players.indexOf(list[1])),
    );
  }
  final canSkip = me.role == Role.jornalista ||
      me.role == Role.esposa ||
      me.role == Role.limpador ||
      me.role == Role.camaleao ||
      me.role == Role.medium;
  final dousedCount = me.role == Role.incendiario ? e.aliveDousedCount : 0;
  return _Picker(
    emoji: me.role.emoji,
    title: me.role.nome,
    subtitle: 'Noite ${e.day} · ${me.role.dica}',
    confirmLabel: me.role == Role.incendiario ? 'Encharcar' : 'Confirmar',
    color: me.role.cor,
    options: options,
    onPick: (p) => e.pickNight(e.players.indexOf(p)),
    altLabel: dousedCount > 0 ? '🔥 Acender o fósforo ($dousedCount)' : null,
    onAlt: dousedCount > 0 ? (_) => e.igniteAct() : null,
    allowZeroForAlt: dousedCount > 0,
    onSkip: canSkip ? e.skipNight : null,
    skipLabel: switch (me.role) {
      Role.esposa => 'Ficar em casa',
      Role.jornalista => 'Guardar o furo',
      Role.limpador => 'Guardar limpeza',
      Role.camaleao => 'Escolher depois',
      _ => 'Pular',
    },
  );
}

Widget _revenge(GameEngine e) {
  final me = e.current;
  if (e.covered) {
    return _handoff(me, 'Sou ${me.name}, último ato', e.uncover);
  }
  return _Picker(
    emoji: '🎯',
    title: 'Vingador',
    subtitle: '${me.name}, você caiu! Escolha alguém para levar junto.',
    confirmLabel: 'Disparar 🎯',
    color: Cores.vermelho,
    options: e.alive,
    onPick: (p) => e.revengePick(e.players.indexOf(p)),
    onSkip: () => e.revengePick(null),
    skipLabel: 'Poupar todos',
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
        ? (p) => e.castVote(e.players.indexOf(p!), weight: 2)
        : policial
            ? (p) => e.arrest(e.players.indexOf(p!))
            : null,
  );
}

Widget _report(BuildContext context, GameEngine e) {
  final dawn = e.phase == Phase.dawn;
  return Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopIn(child: Text(dawn ? '🌅' : '⚖️', style: const TextStyle(fontSize: 72))),
          Text(dawn ? 'AMANHECE...' : 'VEREDITO', style: titulo(30)),
          const SizedBox(height: 14),
          Panel(
            child: Text(
              e.report,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final p in e.players)
                  SizedBox(
                    width: 64,
                    child: Column(
                      children: [
                        PlayerAvatar(
                          name: p.name,
                          emoji: p.avatarEmoji,
                          cor: p.avatarColor != null ? Color(p.avatarColor!) : null,
                          photoPath: p.photoPath,
                          size: 52,
                          alive: p.alive,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: p.alive ? FontWeight.bold : FontWeight.normal,
                            color: p.alive ? Colors.white : Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (dawn) ...[
            const SizedBox(height: 12),
            _DebateTimer(sound: e.sound),
          ],
          const SizedBox(height: 14),
          ChunkyButton(
            label: e.pendingRevenge != null
                ? '🎯 Último ato do Vingador'
                : dawn
                    ? 'Debater e votar'
                    : 'Próxima noite',
            color: e.pendingRevenge != null
                ? Cores.vermelho
                : dawn
                    ? Cores.azul
                    : Cores.roxo,
            expand: true,
            onPressed: e.continueFromReport,
          ),
          if (e.history.isNotEmpty)
            ChunkyButton(
              label: '📜 Diário da mansão',
              color: const Color(0xFF475569),
              expand: true,
              onPressed: () => _showHistory(context, e.history),
            ),
        ],
      ),
    ),
  );
}

Widget _end(BuildContext context, GameEngine e) {
  return Column(
    children: [
      const PopIn(child: Text('🏆', style: TextStyle(fontSize: 80))),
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
                          Text(
                              p.role == p.originalRole
                                  ? p.role.nome
                                  : '${p.originalRole.nome} → ${p.role.nome}',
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
      const SizedBox(height: 12),
      if (e.history.isNotEmpty)
        ChunkyButton(
          label: '📜 Diário da mansão',
          color: const Color(0xFF475569),
          expand: true,
          onPressed: () => _showHistory(context, e.history),
        ),
      ChunkyButton(label: 'Nova partida', expand: true, onPressed: e.reset),
    ],
  );
}

// ---------- Cronômetro de debate ----------

class _DebateTimer extends StatefulWidget {
  final SoundService sound;
  const _DebateTimer({required this.sound});

  @override
  State<_DebateTimer> createState() => _DebateTimerState();
}

class _DebateTimerState extends State<_DebateTimer> {
  static const _defaultSeconds = 120;
  int _remaining = _defaultSeconds;
  Timer? _timer;

  bool get _running => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _timer = null);
      return;
    }
    if (_remaining == 0) _remaining = _defaultSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _timer?.cancel();
        widget.sound.play('alarm.wav');
        setState(() {
          _remaining = 0;
          _timer = null;
        });
      } else {
        setState(() => _remaining--);
      }
    });
    setState(() {});
  }

  void _adjust(int delta) {
    setState(() {
      _remaining = (_remaining + delta).clamp(0, 600);
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _remaining = _defaultSeconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final min = (_remaining ~/ 60).toString().padLeft(2, '0');
    final sec = (_remaining % 60).toString().padLeft(2, '0');
    final urgent = _remaining <= 15;

    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _remaining == 0 ? 'TEMPO ESGOTADO' : 'TIMER DE DEBATE',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: Colors.white70,
                  ),
                ),
                Text(
                  '$min:$sec',
                  style: titulo(24, cor: urgent ? Cores.vermelho : Colors.white),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '-30s',
            onPressed: () => _adjust(-30),
            icon: const Icon(Icons.remove_circle_outline, color: Colors.white),
          ),
          IconButton(
            tooltip: _running ? 'Pausar' : 'Iniciar',
            onPressed: _toggle,
            icon: Icon(
              _running ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: urgent ? Cores.vermelho : Cores.verde,
              size: 32,
            ),
          ),
          IconButton(
            tooltip: '+30s',
            onPressed: () => _adjust(30),
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Reiniciar',
            onPressed: _reset,
            icon: const Icon(Icons.refresh, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

// ---------- Personalizar avatar e Baralho ----------

void _showAvatarEditor(
  BuildContext context,
  PlayerProfile profile,
  VoidCallback onChanged,
) {
  const emojis = ['😎', '🦊', '🐱', '🐺', '👑', '🎭', '💀', '🕵️', '🔥', '🌟', '🍀', '💎'];
  final picker = ImagePicker();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1A1C3A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> pickImage(ImageSource source) async {
          try {
            final file = await picker.pickImage(
              source: source,
              maxWidth: 512,
              imageQuality: 85,
            );
            if (file != null) {
              profile.photoPath = file.path;
              setModalState(() {});
              onChanged();
            }
          } catch (_) {}
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              PlayerAvatar(
                name: profile.name,
                emoji: profile.emoji,
                cor: profile.colorValue != null ? Color(profile.colorValue!) : null,
                photoPath: profile.photoPath,
                size: 84,
              ),
              const SizedBox(height: 12),
              Text('PERSONALIZAR AVATAR', style: titulo(20)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Galeria'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Câmera'),
                  ),
                  if (profile.photoPath != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Remover foto',
                      onPressed: () {
                        profile.photoPath = null;
                        setModalState(() {});
                        onChanged();
                      },
                      icon: const Icon(Icons.delete_outline, color: Cores.vermelho),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Cor de fundo', style: TextStyle(color: Colors.white70)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('Auto'),
                    selected: profile.colorValue == null,
                    onSelected: (_) {
                      profile.colorValue = null;
                      setModalState(() {});
                      onChanged();
                    },
                  ),
                  for (final c in PlayerAvatar.paleta)
                    GestureDetector(
                      onTap: () {
                        profile.colorValue = c.toARGB32();
                        setModalState(() {});
                        onChanged();
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: profile.colorValue == c.toARGB32()
                                ? Colors.white
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Emoji', style: TextStyle(color: Colors.white70)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Inicial'),
                    selected: profile.emoji == null && profile.photoPath == null,
                    onSelected: (_) {
                      profile.emoji = null;
                      profile.photoPath = null;
                      setModalState(() {});
                      onChanged();
                    },
                  ),
                  for (final em in emojis)
                    ChoiceChip(
                      label: Text(em, style: const TextStyle(fontSize: 18)),
                      selected: profile.emoji == em && profile.photoPath == null,
                      onSelected: (_) {
                        profile.emoji = em;
                        profile.photoPath = null;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

void _showDeckBuilder(BuildContext context, GameEngine engine) {
  const classicRoles = {
    Role.assassino,
    Role.cumplice,
    Role.chantagista,
    Role.envenenador,
    Role.detetive,
    Role.medico,
    Role.seguranca,
    Role.vigia,
    Role.jornalista,
    Role.juiz,
    Role.policial,
    Role.testemunha,
    Role.corno,
    Role.esposa,
    Role.valentao,
    Role.civil,
    Role.herdeiro,
  };
  const essentialRoles = {
    Role.assassino,
    Role.detetive,
    Role.medico,
    Role.seguranca,
    Role.civil,
  };

  final groups = [
    ('Time dos Vilões', Cores.vermelho, Role.values.where((r) => r.vilao).toList()),
    ('Time dos Inocentes', Cores.azul, Role.values.where((r) => r.inocente).toList()),
    ('Neutros', Cores.dourado, Role.values.where((r) => r.neutro).toList()),
  ];

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1A1C3A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: engine,
      builder: (_, __) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.94,
        minChildSize: 0.45,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('BARALHO PERSONALIZADO', style: titulo(20), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              '${engine.enabledRoles.length} de ${Role.values.length} papéis ativos',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Todos (31)'),
                  onPressed: () => engine.applyDeckPreset(Role.values.toSet()),
                ),
                ActionChip(
                  label: const Text('Clássico (17)'),
                  onPressed: () => engine.applyDeckPreset(classicRoles),
                ),
                ActionChip(
                  label: const Text('Essencial (5)'),
                  onPressed: () => engine.applyDeckPreset(essentialRoles),
                ),
              ],
            ),
            for (final (label, color, roles) in groups) ...[
              const SizedBox(height: 16),
              Text(label.toUpperCase(), style: titulo(15, cor: color)),
              const SizedBox(height: 6),
              for (final r in roles)
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: engine.enabledRoles.contains(r),
                  onChanged: (r == Role.assassino || r == Role.civil)
                      ? null
                      : (v) => engine.setRoleEnabled(r, v),
                  title: Text('${r.emoji} ${r.nome}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: (r == Role.assassino || r == Role.civil)
                      ? const Text('Obrigatório', style: TextStyle(fontSize: 12))
                      : null,
                ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ---------- Guia de papéis e Diário ----------

void _showRolesGuide(BuildContext context) {
  final groups = [
    ('Time dos Vilões', Cores.vermelho, Role.values.where((r) => r.vilao).toList()),
    (
      'Time dos Inocentes',
      Cores.azul,
      Role.values.where((r) => r.inocente).toList(),
    ),
    ('Neutros', Cores.dourado, Role.values.where((r) => r.neutro).toList()),
  ];

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1A1C3A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      builder: (_, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white30,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text('GUIA DE PAPÉIS (${Role.values.length})',
              style: titulo(22), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          const Text(
            '4–5 jog.: 1 vilão · 6–8: 2 · 9–12: 3 · 13–16: 4\n'
            'Detetive, Médico e 1 Civil sempre entram. Neutros a partir de 5+.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          for (final (label, color, roles) in groups) ...[
            const SizedBox(height: 18),
            Text(label.toUpperCase(), style: titulo(16, cor: color)),
            const SizedBox(height: 8),
            for (final r in roles)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlayerAvatar(name: r.nome, emoji: r.emoji, cor: r.cor, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.nome,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(r.descricao,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13, height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

void _showHistory(BuildContext context, List<String> history) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1A1C3A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white30,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text('DIÁRIO DA MANSÃO', style: titulo(22), textAlign: TextAlign.center),
          const SizedBox(height: 14),
          for (final entry in history) ...[
            Panel(
              padding: const EdgeInsets.all(14),
              child: Text(
                entry,
                style: const TextStyle(fontSize: 15, height: 1.35),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    ),
  );
}
