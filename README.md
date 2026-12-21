# 🔍 Caso Fechado

Jogo de dedução social desenvolvido em **Flutter/Dart**, inspirado em *Wolvesville* e pensado para jogar presencialmente no modo **passe o celular** (4 a 16 jogadores).

> Um assassino está à solta na mansão... Use as habilidades do seu papel à noite, debata durante o dia e vote para descobrir quem é o culpado antes que os vilões assumam o controle.

## ✨ Destaques

- **Modo local (1 dispositivo):** telas de transição (*"Passe o celular para..."*) escondem informações privadas entre os turnos.
- **Anti-metagaming:** durante a noite, até quem não tem ação ativa recebe sua vez (*"Você dorme"*), evitando que os outros deduzam papéis pelo tempo de turno.
- **17 papéis** distribuídos entre **Vilões**, **Inocentes** e **Neutro**, com interações ricas entre eles.
- **Visual animado:** transição dinâmica dia/noite, estrelas no céu noturno, botões com feedback de clique e avatares com cores geradas a partir do nome.
- **Zero dependências externas** além do próprio SDK do Flutter.

## 🎲 Como funciona a partida

1. **Preparação:** adicione de **4 a 16 jogadores** e toque em **JOGAR**.
2. **Revelação:** cada jogador vê secretamente seu papel (os vilões descobrem quem são seus aliados, o Herdeiro descobre seus parentes e todos — exceto o próprio Corno — descobrem quem é o Corno).
3. **Noite:** todos passam o celular em ordem e executam suas habilidades em segredo.
4. **Amanhecer:** o jogo anuncia as mortes, ameaças, matérias de jornal e prisões da noite.
5. **Debate e Votação:** os sobreviventes discutem e votam secretamente em quem deve ser preso (avisos privados da noite são exibidos no turno de votação de cada jogador).
6. **Veredito:** o mais votado é preso (empates não prendem ninguém) e o ciclo recomeça até haver um vencedor.

### Condições de vitória

- **Time dos Inocentes:** vence quando não restam `Assassino` nem `Envenenador` vivos.
- **Time dos Vilões:** vence quando o número de vilões vivos é maior ou igual ao restante dos jogadores vivos.
- **Herdeiro (Neutro):** vence se estiver vivo enquanto seus dois parentes estiverem mortos (podendo vencer sozinho ou junto com o time vencedor).

### Distribuição de papéis

| Jogadores | Vilões | Detalhes |
| :---: | :---: | :--- |
| 4 – 5 | 1 | `Assassino` |
| 6 – 8 | 2 | `Assassino` + 1 auxiliar aleatório |
| 9 – 12 | 3 | `Assassino` + 2 auxiliares aleatórios |
| 13 – 16 | 4 | `Assassino` + 3 auxiliares aleatórios |

- Toda partida inclui **Detetive**, **Médico legista** e pelo menos **1 Civil**.
- O **Herdeiro** só entra em partidas com **7 ou mais jogadores**.

## 🎭 Papéis

### Time dos Vilões

| Papel | Ação |
| :--- | :--- |
| 🔪 **Assassino** | Elimina um morador por noite sem ser descoberto. |
| 🎭 **Cúmplice** | Ajuda os vilões. Não tem ação noturna, mas o Detetive não consegue identificá-lo. |
| ✉️ **Chantagista** | Ameaça um jogador por noite, silenciando-o e impedindo seu voto no dia seguinte. |
| 🧪 **Envenenador** | Envenena um jogador por noite; a vítima é avisada em segredo e morre na noite seguinte, salvo proteção do Médico. |

### Time dos Inocentes

| Papel | Ação |
| :--- | :--- |
| 🕵️ **Detetive** | Investiga um jogador por noite (*suspeito* ou *inocente* — apenas o Assassino aparece como suspeito). |
| 🩺 **Médico legista** | Protege um jogador por noite (também cura envenenamento). Não pode repetir o mesmo alvo em noites seguidas e só pode se proteger uma vez. |
| 🛡️ **Segurança** | Guarda outro jogador; se o Assassino atacá-lo, o Segurança morre no lugar. |
| 🔭 **Vigia** | Observa uma casa e descobre, antes de votar, quem visitou o morador naquela noite. |
| 📰 **Jornalista** | Uma vez por partida, revela publicamente o papel de um jogador no amanhecer. |
| ⚖️ **Juiz** | Uma vez por partida, pode fazer seu voto valer dobrado. |
| 👮 **Policial** | Uma vez por partida, no lugar do voto, prende alguém na cadeia durante a próxima noite (sem agir e protegido de ataques). |
| 😨 **Testemunha assustada** | Uma vez por partida, arrisca olhar e recebe 3 nomes (um deles é o Assassino), mas os vilões descobrem quem ela é. |
| 🦌 **Corno** | Não tem ação noturna. Todos sabem que ele é o Corno, menos ele mesmo (que se vê como Civil). |
| 💋 **Esposa infiel** | Pode passar a noite na casa de alguém para escapar do Assassino; mas morre se visitar o Assassino ou se o anfitrião for assassinado. |
| 💪 **Valentão** | Sobrevive a um ataque do Assassino (sendo avisado em segredo), mas morre se for atacado em duas noites seguidas. |
| 🙂 **Civil** | Dorme à noite e participa do debate e da votação durante o dia. |

### Neutro

| Papel | Objetivo |
| :--- | :--- |
| 🗝️ **Herdeiro** | Conhece dois parentes e vence estando vivo com ambos mortos. |

## 📁 Estrutura do projeto

```text
lib/
├── main.dart          # Ponto de entrada e tema escuro do app
├── game/
│   ├── models.dart    # Enum Role, metadados dos papéis e classe Player
│   └── engine.dart    # Máquina de estados (GameEngine) e resolução das fases
└── ui/
    ├── screens.dart   # Telas: setup, revelação, noite, votação, relatórios e fim
    └── widgets.dart   # Fundo dia/noite, estrelas, botões, painéis, avatares e animações
test/
└── widget_test.dart   # Teste de fumaça da tela inicial
```

## 🚀 Como rodar localmente

### Pré-requisitos

- **Flutter SDK** compatível com Dart `^3.3.0`
- **Android SDK** e emulador ou dispositivo físico (ou Chrome/Windows)
- **JDK 17+** para compilação Android com Gradle 9.3.1

### Passos

```bash
git clone https://github.com/gabriel-augustodev/Caso-Fechado.git
cd Caso-Fechado
flutter pub get
flutter run
```

> **Nota sobre JDK no Android:** o arquivo `android/gradle.properties` aponta atualmente para `C:/Program Files/Java/jdk-17`. Se o seu JDK estiver em outro caminho (ou no Linux/macOS), ajuste `org.gradle.java.home` ou remova a linha e configure com `flutter config --jdk-dir=<caminho-do-jdk>`.

### Testes e análise

```bash
flutter analyze
flutter test
```
