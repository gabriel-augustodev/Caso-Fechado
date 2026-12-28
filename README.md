# 🔍 Caso Fechado

Jogo de dedução social desenvolvido em **Flutter/Dart**, inspirado em *Wolvesville* e pensado para jogar presencialmente no modo **passe o celular** (4 a 16 jogadores).

> Um assassino está à solta na mansão... Use as habilidades do seu papel à noite, debata durante o dia e vote para descobrir quem é o culpado antes que os vilões assumam o controle.

## ✨ Destaques

- **Modo local (1 dispositivo):** telas de transição (*"Passe o celular para..."*) escondem informações privadas entre os turnos.
- **Anti-metagaming:** durante a noite, até quem não tem ação ativa recebe sua vez (*"Você dorme"*), evitando que os outros deduzam papéis pelo tempo de turno.
- **31 papéis** distribuídos entre **Vilões (8)**, **Inocentes (17)** e **Neutros (6)**, com interações ricas entre eles.
- **Recursos extras:** guia completo de papéis na tela inicial, timer de debate no amanhecer e **Diário da mansão** com histórico da partida.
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

- **Time dos Inocentes:** vence quando não restam `Assassino`, `Envenenador`, `Infiltrado`, `Maníaco` nem `Incendiário` vivos.
- **Time dos Vilões:** vence quando os vilões vivos empatam ou superam o restante dos jogadores (desde que não haja `Maníaco` ou `Incendiário` vivos).
- **Neutros:** `Herdeiro` vence com os dois parentes mortos; `Bode expiatório` e `Caçador de cabeças` vencem imediatamente pela votação; `Maníaco` e `Incendiário` vencem como últimos sobreviventes; `Camaleão` assume o papel e o time do alvo escolhido quando ele morre.

### Distribuição de papéis

| Jogadores | Vilões | Detalhes |
| :---: | :---: | :--- |
| 4 – 5 | 1 | `Assassino` |
| 6 – 8 | 2 | `Assassino` + 1 auxiliar aleatório |
| 9 – 12 | 3 | `Assassino` + 2 auxiliares aleatórios |
| 13 – 16 | 4 | `Assassino` + 3 auxiliares aleatórios |

- Toda partida inclui **Detetive**, **Médico legista** e pelo menos **1 Civil**.
- **Neutros** entram a partir de **5+ jogadores** (máximo 1 até 9 jogadores; até 2 em mesas de 10+); **Confidentes** podem entrar em par a partir de **9+ jogadores**.

## 🎭 Papéis (31)

### Time dos Vilões (8)

| Papel | Ação |
| :--- | :--- |
| 🔪 **Assassino** | Elimina um morador por noite sem ser descoberto. |
| 🎭 **Cúmplice** | Ajuda os vilões. Não tem ação noturna, mas o Detetive não consegue identificá-lo. |
| ✉️ **Chantagista** | Ameaça um jogador por noite, silenciando-o e impedindo seu voto no dia seguinte. |
| 🧪 **Envenenador** | Envenena um jogador por noite; a vítima é avisada em segredo e morre na noite seguinte, salvo proteção do Médico (ou adiamento na cadeia). |
| 🪄 **Falsificador** | Planta provas falsas em um jogador para que ele apareça como `SUSPEITO` para o Detetive naquela noite (sem repetir o mesmo alvo seguido). |
| 🧹 **Limpador** *(1x)* | Se o alvo escolhido morrer naquela noite, seu papel não é revelado ao amanhecer. |
| 💡 **Sabotador** *(1x)* | Causa um apagão na mansão: todos os investigadores ficam sem pistas naquela noite. |
| 🕶️ **Infiltrado** | Conhece os vilões, parece inocente para o Detetive e assume como `Assassino` se o principal morrer. |

### Time dos Inocentes (17)

| Papel | Ação |
| :--- | :--- |
| 🕵️ **Detetive** | Investiga um jogador por noite (*suspeito* ou *inocente*) — resultado entregue antes do voto. |
| 🩺 **Médico legista** | Protege um jogador por noite (também cura envenenamento e incêndio). Não pode repetir o mesmo alvo em noites seguidas e só se protege uma vez. |
| 🛡️ **Segurança** | Guarda outro jogador; se alguém o atacar à noite, o Segurança morre no lugar. |
| 🔭 **Vigia** | Observa uma casa e descobre, antes do voto, quem visitou o morador naquela noite. |
| 📰 **Jornalista** *(1x)* | Revela publicamente o papel de um jogador no amanhecer. |
| ⚖️ **Juiz** *(1x)* | Pode fazer seu voto valer dobrado. |
| 👮 **Policial** *(1x)* | No lugar do voto, prende alguém na cadeia durante a próxima noite (sem agir e protegido de ataques). |
| 😨 **Testemunha assustada** *(1x)* | Recebe 3 nomes (um deles é o Assassino), mas se sobreviver à noite os vilões descobrem quem ela é. |
| 🦌 **Corno** | Não tem ação noturna. Todos sabem que ele é o Corno, menos ele mesmo (que se vê como Civil). |
| 💋 **Esposa infiel** | Pode passar a noite na casa de alguém para escapar de ataques; morre se visitar o Assassino/Maníaco ou se o anfitrião morrer. |
| 💪 **Valentão** | Sobrevive a um ataque noturno (avisado em segredo), mas morre se for atacado em duas noites seguidas. |
| 🧬 **Perito** | Compara dois jogadores por noite e descobre se são do mesmo time ou de times diferentes. |
| 🗣️ **Fofoqueira** | Observa um morador e descobre se ele saiu de casa à noite ou ficou dormindo. |
| 🎯 **Vingador** | Sem ação noturna. Se morrer (à noite ou na votação), pode levar um jogador junto antes de cair. |
| 🔮 **Médium** | A partir da noite 2, consulta um morto para saber quem o visitou na noite da morte (ou em quem ele votou). |
| 🤝 **Confidente** | Começa sabendo quem é o outro Confidente inocente da partida. |
| 🙂 **Civil** | Dorme à noite e participa do debate e da votação durante o dia. |

### Neutros (6)

| Papel | Objetivo |
| :--- | :--- |
| 🗝️ **Herdeiro** | Conhece dois parentes e vence estando vivo com ambos mortos. |
| 🤡 **Bode expiatório** | Vence sozinho e imediatamente se for preso pela votação do dia. |
| 🏷️ **Caçador de cabeças** | Recebe um alvo inocente e vence sozinho se ele for preso na votação (se morrer fora dela, vira Bode expiatório). |
| 🔥 **Incendiário** | Encharca moradores com gasolina em segredo ou acende o fósforo para eliminar todos os marcados de uma vez. |
| 🪓 **Maníaco** | Assassino solo: elimina um morador por noite e vence sendo o último sobrevivente. |
| 🦎 **Camaleão** *(1x)* | Escolhe um jogador; quando ele morrer, assume secretamente o papel e o time dele. |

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

> **Nota sobre JDK no Android:** se o Flutter detectar um JDK antigo (ex.: 11) em vez do JDK 17+, configure com `flutter config --jdk-dir=<caminho-do-jdk>`.

### Testes e análise

```bash
flutter analyze
flutter test
```
