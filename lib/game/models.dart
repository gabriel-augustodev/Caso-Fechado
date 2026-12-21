enum Role {
  // Vilões
  assassino,
  cumplice,
  chantagista,
  envenenador,
  // Inocentes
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
  civil,
  // Neutro
  herdeiro,
}

extension RoleInfo on Role {
  String get nome => switch (this) {
        Role.assassino => 'Assassino',
        Role.cumplice => 'Cúmplice',
        Role.chantagista => 'Chantagista',
        Role.envenenador => 'Envenenador',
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
        Role.civil => 'Civil',
        Role.herdeiro => 'Herdeiro',
      };

  String get descricao => switch (this) {
        Role.assassino => 'Elimine um morador por noite sem ser descoberto.',
        Role.cumplice =>
          'Ajuda o assassino. Não tem poder noturno, mas o detetive não consegue te identificar.',
        Role.chantagista =>
          'Cada noite, ameace um jogador: ele ficará calado e não poderá votar no dia seguinte.',
        Role.envenenador =>
          'Envenene um jogador por noite: ele morre na noite seguinte, a menos que o médico o proteja. A vítima é avisada em segredo.',
        Role.detetive =>
          'Investigue um jogador por noite: suspeito ou inocente? (Só o assassino aparece como suspeito.)',
        Role.medico =>
          'Proteja um jogador por noite (também cura envenenamento). Não pode proteger a mesma pessoa duas noites seguidas e só pode proteger a si mesmo uma vez.',
        Role.seguranca =>
          'Guarde um jogador (não você). Se o assassino o atacar, você morre no lugar dele.',
        Role.vigia =>
          'Observe a casa de um jogador. Antes da votação, você descobre quem o visitou durante a noite.',
        Role.jornalista =>
          'Uma vez por partida, publique um furo: o papel de um jogador é revelado a todos no amanhecer.',
        Role.juiz =>
          'Seu voto pode valer dobrado, uma única vez por partida (escolha na hora de votar).',
        Role.policial =>
          'Uma única vez, no lugar do seu voto, prenda um jogador: ele passa a próxima noite na cadeia, sem poder agir e protegido de ataques.',
        Role.testemunha =>
          'Uma vez por partida, arrisque-se a olhar: você recebe 3 nomes e um deles é o assassino. Mas os vilões descobrem quem você é.',
        Role.corno =>
          'Você não faz nada à noite. Todos sabem que você é o corno... menos você, que se vê como civil.',
        Role.esposa =>
          'Cada noite, pode passar a noite na casa de alguém: fora de casa, o assassino não consegue te matar. Mas se for à casa do assassino você morre, e se seu anfitrião for morto você morre junto.',
        Role.valentao =>
          'Sobrevive a uma tentativa do assassino, mas não resiste a duas noites seguidas. Você é avisado em segredo.',
        Role.civil =>
          'Você dorme tranquilo à noite. Durante o dia, debata, acuse e vote.',
        Role.herdeiro =>
          'Neutro. Você conhece dois parentes seus. Vença sendo o último sobrevivente da sua família (você vivo e os dois mortos).',
      };

  String get dica => switch (this) {
        Role.assassino => 'Escolha quem eliminar.',
        Role.chantagista => 'Escolha quem silenciar.',
        Role.envenenador => 'Escolha quem envenenar.',
        Role.detetive => 'Escolha quem investigar.',
        Role.medico => 'Escolha quem proteger.',
        Role.seguranca => 'Escolha quem guardar.',
        Role.vigia => 'Escolha qual casa observar.',
        Role.jornalista => 'Escolha de quem revelar o papel.',
        Role.esposa => 'Escolha onde passar a noite.',
        _ => 'Você dorme esta noite.',
      };

  bool get vilao =>
      this == Role.assassino ||
      this == Role.cumplice ||
      this == Role.chantagista ||
      this == Role.envenenador;

  String get time => vilao
      ? 'Time dos Vilões'
      : this == Role.herdeiro
          ? 'Neutro'
          : 'Time dos Inocentes';
}

class Player {
  final String name;
  final Role role;
  bool alive = true;

  /// Habilidades de uso único (jornalista, juiz, policial, testemunha).
  bool usedAbility = false;

  Player(this.name, this.role);
}
