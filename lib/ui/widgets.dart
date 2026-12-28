import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../game/models.dart';

class Cores {
  static const nightTop = Color(0xFF141737);
  static const nightBottom = Color(0xFF4B2E83);
  static const dayTop = Color(0xFFFFD36E);
  static const dayBottom = Color(0xFFFF8E5E);
  static const verde = Color(0xFF3DBE6C);
  static const vermelho = Color(0xFFE5484D);
  static const azul = Color(0xFF3B82F6);
  static const dourado = Color(0xFFF5B301);
  static const roxo = Color(0xFF8B5CF6);
}

extension RoleVisual on Role {
  String get emoji => switch (this) {
        Role.assassino => '🔪',
        Role.cumplice => '🎭',
        Role.chantagista => '✉️',
        Role.envenenador => '🧪',
        Role.falsificador => '🪄',
        Role.limpador => '🧹',
        Role.sabotador => '💡',
        Role.infiltrado => '🕶️',
        Role.detetive => '🕵️',
        Role.medico => '🩺',
        Role.seguranca => '🛡️',
        Role.vigia => '🔭',
        Role.jornalista => '📰',
        Role.juiz => '⚖️',
        Role.policial => '👮',
        Role.testemunha => '😨',
        Role.corno => '🦌',
        Role.esposa => '💋',
        Role.valentao => '💪',
        Role.perito => '🧬',
        Role.fofoqueira => '🗣️',
        Role.vingador => '🎯',
        Role.medium => '🔮',
        Role.confidente => '🤝',
        Role.civil => '🙂',
        Role.herdeiro => '🗝️',
        Role.bodeExpiatorio => '🤡',
        Role.cacadorCabecas => '🏷️',
        Role.incendiario => '🔥',
        Role.maniaco => '🪓',
        Role.camaleao => '🦎',
      };

  Color get cor => switch (this) {
        Role.assassino => Cores.vermelho,
        Role.cumplice => Cores.roxo,
        Role.chantagista => const Color(0xFFBE185D),
        Role.envenenador => const Color(0xFF65A30D),
        Role.falsificador => const Color(0xFF7E22CE),
        Role.limpador => const Color(0xFF475569),
        Role.sabotador => const Color(0xFF334155),
        Role.infiltrado => const Color(0xFF991B1B),
        Role.detetive => Cores.azul,
        Role.medico => Cores.verde,
        Role.seguranca => const Color(0xFF0891B2),
        Role.vigia => const Color(0xFF0D9488),
        Role.jornalista => const Color(0xFFEA580C),
        Role.juiz => const Color(0xFFCA8A04),
        Role.policial => const Color(0xFF1D4ED8),
        Role.testemunha => const Color(0xFFA78BFA),
        Role.corno => const Color(0xFF92400E),
        Role.esposa => const Color(0xFFEC4899),
        Role.valentao => const Color(0xFF57534E),
        Role.perito => const Color(0xFF0284C7),
        Role.fofoqueira => const Color(0xFFDB2777),
        Role.vingador => const Color(0xFFB91C1C),
        Role.medium => const Color(0xFF6D28D9),
        Role.confidente => const Color(0xFF0F766E),
        Role.civil => const Color(0xFFF59E0B),
        Role.herdeiro => const Color(0xFFFACC15),
        Role.bodeExpiatorio => const Color(0xFFF59E0B),
        Role.cacadorCabecas => const Color(0xFFD97706),
        Role.incendiario => const Color(0xFFEA580C),
        Role.maniaco => const Color(0xFF7C2D12),
        Role.camaleao => const Color(0xFF16A34A),
      };
}

TextStyle titulo(double size, {Color cor = Colors.white}) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w900,
      color: cor,
      letterSpacing: 1,
      shadows: const [Shadow(color: Color(0x99000000), offset: Offset(0, 3))],
    );

// ---------- Fundo dia/noite ----------

class GameBackground extends StatelessWidget {
  final bool night;
  final Widget child;
  const GameBackground({super.key, required this.night, required this.child});

  @override
  Widget build(BuildContext context) {
    const dur = Duration(milliseconds: 700);
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: dur,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: night
                  ? const [Cores.nightTop, Cores.nightBottom]
                  : const [Cores.dayTop, Cores.dayBottom],
            ),
          ),
        ),
        AnimatedOpacity(
          opacity: night ? 1 : 0,
          duration: dur,
          child: const CustomPaint(painter: _StarsPainter()),
        ),
        AnimatedOpacity(
          opacity: night ? 1 : 0,
          duration: dur,
          child: const Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 110,
              width: double.infinity,
              child: CustomPaint(painter: _HillsPainter()),
            ),
          ),
        ),
        Positioned(
          top: 40,
          right: 24,
          child: AnimatedSwitcher(
            duration: dur,
            child: Text(
              night ? '🌙' : '☀️',
              key: ValueKey(night),
              style: const TextStyle(fontSize: 44),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(7);
    for (var i = 0; i < 45; i++) {
      final paint = Paint()
        ..color = Color.fromRGBO(255, 255, 255, 0.4 + r.nextDouble() * 0.6);
      canvas.drawCircle(
        Offset(r.nextDouble() * size.width, r.nextDouble() * size.height * 0.7),
        r.nextDouble() * 1.6 + 0.4,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HillsPainter extends CustomPainter {
  const _HillsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final back = Path()
      ..moveTo(0, size.height * 0.55)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.1, size.width * 0.55, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.72, size.width, size.height * 0.2)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0x3316302B));

    final front = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.42, size.width * 0.7, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.88, size.height * 0.88, size.width, size.height * 0.62)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0x55122B24));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------- Botão "gordinho" ----------

class ChunkyButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final bool expand;
  final double padH;

  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = Cores.verde,
    this.expand = false,
    this.padH = 28,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final base = enabled ? widget.color : const Color(0xFF6B7280);
    final hsl = HSLColor.fromColor(base);
    final dark =
        hsl.withLightness((hsl.lightness * 0.6).clamp(0.0, 1.0).toDouble()).toColor();

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onPressed!();
            }
          : null,
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: widget.expand ? double.infinity : null,
        margin: EdgeInsets.only(top: _down ? 5 : 0, bottom: _down ? 0 : 5),
        padding: EdgeInsets.symmetric(horizontal: widget.padH, vertical: 14),
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: dark, width: 3),
          boxShadow: _down ? [] : [BoxShadow(color: dark, offset: const Offset(0, 5))],
        ),
        child: Center(
          child: Text(
            widget.label,
            style: titulo(18),
          ),
        ),
      ),
    );
  }
}

// ---------- Painel ----------

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0x66101028),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x33FFFFFF), width: 2),
      ),
      child: child,
    );
  }
}

// ---------- Avatar ----------

class PlayerAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool alive;
  final String? emoji;
  final Color? cor;
  final String? photoPath;

  const PlayerAvatar({
    super.key,
    required this.name,
    this.size = 64,
    this.alive = true,
    this.emoji,
    this.cor,
    this.photoPath,
  });

  static const paleta = [
    Color(0xFFEF6C57),
    Color(0xFF3FA9F5),
    Color(0xFF5BC46E),
    Color(0xFFB36AE2),
    Color(0xFFF2A93B),
    Color(0xFF2EC4B6),
    Color(0xFFE85D9E),
    Color(0xFF7A8CF0),
  ];

  Color _corPorNome() {
    var h = 0;
    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return paleta[h % paleta.length];
  }

  @override
  Widget build(BuildContext context) {
    final base = alive ? (cor ?? _corPorNome()) : const Color(0xFF6B7280);
    final hasPhoto =
        alive && photoPath != null && photoPath!.isNotEmpty && File(photoPath!).existsSync();
    final label = !alive
        ? '🪦'
        : (emoji ??
            (name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase()));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(base, Colors.white, 0.3)!, base],
        ),
        border: Border.all(color: Colors.white, width: size * 0.045),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), offset: Offset(0, 4), blurRadius: 6),
        ],
      ),
      child: hasPhoto
          ? ClipOval(
              child: Image.file(
                File(photoPath!),
                fit: BoxFit.cover,
                width: size,
                height: size,
              ),
            )
          : Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: size * 0.45,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
    );
  }
}

// ---------- Animação de entrada ----------

class PopIn extends StatelessWidget {
  final Widget child;
  const PopIn({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (_, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );
  }
}
