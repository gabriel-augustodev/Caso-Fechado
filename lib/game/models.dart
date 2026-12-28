enum Role {
  // Vilões (8)
  assassino,
  cumplice,
  chantagista,
  envenenador,
  falsificador,
  limpador,
  sabotador,
  infiltrado,
  // Inocentes (17)
  detetive,
  medico,
  seguranca,
  vigia,
  jornalista,
  juiz,
  policial,
  testemunha,
  corno,
  esposa,
  valentao,
  perito,
  fofoqueira,
  vingador,
  medium,
  confidente,
  civil,
  // Neutros (6)
  herdeiro,
  bodeExpiatorio,
  cacadorCabecas,
  incendiario,
  maniaco,
  camaleao,
}

extension RoleInfo on Role {
  String get nome => switch (this) {
        Role.assassino => 'Assassino',
        Role.cumplice => 'Cúmplice',
        Role.chantagista => 'Chantagista',
        Role.envenenador => 'Envenenador',
        Role.falsificador => 'Falsificador',
        Role.limpador => 'Limpador',
        Role.sabotador => 'Sabotador',
        Role.infiltrado => 'Infiltrado',
        Role.detetive => 'Detetive',
        Role.medico => 'Médico legista',
        Role.seguranca => 'Segurança',
        Role.vigia => 'Vigia',
        Role.jornalista => 'Jornalista',
        Role.juiz => 'Juiz',
        Role.policial => 'Policial',
        Role.testemunha => 'Testemunha assustada',
        Role.corno => 'Corno',
        Role.esposa => 'Esposa infiel',
        Role.valentao => 'Valentão',
        Role.perito => 'Perito',
        Role.fofoqueira => 'Fofoqueira',
        Role.vingador => 'Vingador',
        Role.medium => 'Médium',
        Role.confidente => 'Confidente',
        Role.civil => 'Civil',
        Role.herdeiro => 'Herdeiro',
        Role.bodeExpiatorio => 'Bode expiatório',
        Role.cacadorCabecas => 'Caçador de cabeças',
        Role.incendiario => 'Incendiário',
        Role.maniaco => 'Maníaco',
        Role.camaleao => 'Camaleão',
      };

  String get descricao => switch (this) {
        Role.assassino => 'Elimine um morador por noite sem ser descoberto.',
        Role.cumplice =>
          'Ajuda o assassino. Não tem poder noturno, mas o detetive não consegue te identificar.',
        Role.chantagista =>
          'Cada noite, ameace um jogador: ele ficará calado e não poderá votar no dia seguinte.',
        Role.envenenador =>
          'Envenene um jogador por noite: ele morre na noite seguinte, a menos que o médico o proteja. A vítima é avisada em segredo.',
        Role.falsificador =>
          'Cada noite, plante provas falsas em alguém: ele aparece como suspeito para o detetive nessa noite (não pode repetir o mesmo alvo seguido).',
        Role.limpador =>
          'Uma vez por partida, limpe uma cena: se o alvo escolhido morrer nessa noite, o papel dele não será revelado ao amanhecer.',
        Role.sabotador =>
          'Uma vez por partida, cause um apagão: nesta noite, todos os investigadores ficam sem pistas.',
        Role.infiltrado =>
          'Conhece os vilões e parece inocente para o detetive. Se o assassino morrer, você assume o lugar dele.',
        Role.detetive =>
          'Investigue um jogador por noite: suspeito ou inocente? (O resultado chega no relatório privado antes do seu voto.)',
        Role.medico =>
          'Proteja um jogador por noite (também cura envenenamento e incêndio). Não pode repetir o mesmo alvo duas noites seguidas e só se protege uma vez.',
        Role.seguranca =>
          'Guarde um jogador (não você). Se alguém o atacar à noite, você morre no lugar dele.',
        Role.vigia =>
          'Observe a casa de um jogador. Antes da votação, você descobre quem o visitou durante a noite.',
        Role.jornalista =>
          'Uma vez por partida, publique um furo: o papel de um jogador é revelado a todos no amanhecer.',
        Role.juiz =>
          'Seu voto pode valer dobrado, uma única vez por partida (escolha na hora de votar).',
        Role.policial =>
          'Uma única vez, no lugar do seu voto, prenda um jogador: ele passa a próxima noite na cadeia, sem poder agir e protegido de ataques.',
        Role.testemunha =>
          'Uma vez por partida, arrisque-se a olhar: você recebe 3 nomes e um deles é o assassino. Se sobreviver à noite, os vilões descobrem quem você é.',
        Role.corno =>
          'Você não faz nada à noite. Todos sabem que você é o corno... menos você, que se vê como civil.',
        Role.esposa =>
          'Cada noite, pode passar a noite na casa de alguém: fora de casa, escapa de ataques. Mas morre se visitar o assassino/maníaco ou se seu anfitrião morrer.',
        Role.valentao =>
          'Sobrevive a um ataque noturno, mas não resiste a duas noites seguidas. Você é avisado em segredo.',
        Role.perito =>
          'Compare dois jogadores por noite e descubra, antes do voto, se eles são do mesmo time ou de times diferentes.',
        Role.fofoqueira =>
          'Observe um morador e descubra, antes do voto, se ele saiu de casa ou ficou dormindo esta noite.',
        Role.vingador =>
          'Sem ação noturna. Se morrer (à noite ou na votação), pode escolher um jogador para levar junto.',
        Role.medium =>
          'A partir da noite 2, escolha um morador já morto para saber quem o visitou na noite da morte (ou em quem ele votou).',
        Role.confidente =>
          'Você e outro confidente sabem desde o início que ambos são inocentes.',
        Role.civil =>
          'Você dorme tranquilo à noite. Durante o dia, debata, acuse e vote.',
        Role.herdeiro =>
          'Neutro. Você conhece dois parentes seus. Vença sendo o último sobrevivente da sua família (você vivo e os dois mortos).',
        Role.bodeExpiatorio =>
          'Neutro. Seu objetivo é ser preso pela votação do dia: se conseguir, vence sozinho imediatamente!',
        Role.cacadorCabecas =>
          'Neutro. Você recebe um alvo inocente; vença sozinho se ele for preso na votação. Se morrer fora da votação, você vira Bode expiatório.',
        Role.incendiario =>
          'Neutro. Cada noite encharque um jogador com gasolina (em segredo) ou acenda o fósforo para eliminar todos os marcados de uma vez. Vença sendo o último vivo.',
        Role.maniaco =>
          'Neutro. Assassino solo: elimine um morador por noite de forma independente. Vença sendo o último sobrevivente.',
        Role.camaleao =>
          'Neutro. Uma vez, escolha um jogador: quando ele morrer, você assume secretamente o papel e o time dele.',
      };

  String get dica => switch (this) {
        Role.assassino || Role.maniaco => 'Escolha quem eliminar.',
        Role.chantagista => 'Escolha quem silenciar.',
        Role.envenenador => 'Escolha quem envenenar.',
        Role.falsificador => 'Escolha em quem plantar provas falsas.',
        Role.limpador => 'Escolha de quem apagar as evidências.',
        Role.detetive => 'Escolha quem investigar.',
        Role.medico => 'Escolha quem proteger.',
        Role.seguranca => 'Escolha quem guardar.',
        Role.vigia => 'Escolha qual casa observar.',
        Role.jornalista => 'Escolha de quem revelar o papel.',
        Role.esposa => 'Escolha onde passar a noite.',
        Role.perito => 'Escolha 2 jogadores para comparar.',
        Role.fofoqueira => 'Escolha de quem saber o paradeiro.',
        Role.medium => 'Escolha um morador morto para consultar.',
        Role.incendiario => 'Encharque alguém ou acenda o fósforo.',
        Role.camaleao => 'Escolha quem copiar quando morrer.',
        _ => 'Você dorme esta noite.',
      };

  bool get vilao =>
      this == Role.assassino ||
      this == Role.cumplice ||
      this == Role.chantagista ||
      this == Role.envenenador ||
      this == Role.falsificador ||
      this == Role.limpador ||
      this == Role.sabotador ||
      this == Role.infiltrado;

  bool get neutro =>
      this == Role.herdeiro ||
      this == Role.bodeExpiatorio ||
      this == Role.cacadorCabecas ||
      this == Role.incendiario ||
      this == Role.maniaco ||
      this == Role.camaleao;

  bool get inocente => !vilao && !neutro;

  String get time => vilao
      ? 'Time dos Vilões'
      : neutro
          ? 'Neutro'
          : 'Time dos Inocentes';
}

class PlayerProfile {
  String name;
  String? emoji;
  int? colorValue;
  String? photoPath;

  PlayerProfile(this.name, {this.emoji, this.colorValue, this.photoPath});

  PlayerProfile copy() => PlayerProfile(
        name,
        emoji: emoji,
        colorValue: colorValue,
        photoPath: photoPath,
      );
}

class Player {
  final String name;
  final Role originalRole;
  Role role;
  bool alive = true;
  final String? avatarEmoji;
  final int? avatarColor;
  final String? photoPath;

  /// Habilidades de uso único (jornalista, juiz, policial, testemunha, limpador, sabotador, camaleao).
  bool usedAbility = false;

  Player(
    this.name,
    this.role, {
    this.avatarEmoji,
    this.avatarColor,
    this.photoPath,
  }) : originalRole = role;
}
