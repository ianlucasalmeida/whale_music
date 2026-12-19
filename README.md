<p align="center">
  <img src="assets/new_logo.png" alt="Whale Music Logo" width="150"/>
</p>

# Whale Music

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![just_audio](https://img.shields.io/badge/just__audio-FF6B6B?style=for-the-badge&logo=audiomack&logoColor=white)
![audio_service](https://img.shields.io/badge/audio__service-4A90D9?style=for-the-badge&logo=android&logoColor=white)
![on_audio_query](https://img.shields.io/badge/on__audio__query-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![rxdart](https://img.shields.io/badge/rxdart-B7178C?style=for-the-badge&logo=dart&logoColor=white)
![palette_generator](https://img.shields.io/badge/palette__generator-FF9F1C?style=for-the-badge&logo=color&logoColor=white)
![fl_chart](https://img.shields.io/badge/fl__chart-00B4D8?style=for-the-badge&logo=chartdotjs&logoColor=white)
![get_it](https://img.shields.io/badge/get__it-6C5CE7?style=for-the-badge&logo=dependencyinjection&logoColor=white)
![shared_preferences](https://img.shields.io/badge/shared__preferences-2D3436?style=for-the-badge&logo=android&logoColor=white)
![sqflite](https://img.shields.io/badge/sqflite-003B57?style=for-the-badge&logo=sqlite&logoColor=white)
![permission_handler](https://img.shields.io/badge/permission__handler-E74C3C?style=for-the-badge&logo=shield&logoColor=white)

Reprodutor de áudio local para Android desenvolvido em Flutter, com foco em execução offline, interface translúcida em glassmorphism de alto contraste e controle preciso de fila e estatísticas de reprodução.

## Sumário

- [Principais Recursos](#principais-recursos)
- [Stack Tecnológica](#stack-tecnológica)
- [Estrutura do Projeto](#estrutura-do-projeto)
- [Como Executar](#como-executar)
- [Novidades da Versão 2.0.0](#novidades-da-versão-200)
- [Autor](#autor)

## Principais Recursos

### Interface e Navegação

- **Design Glassmorphism Unificado:** superfícies translúcidas (`GlassContainer`), gradientes profundos (Azul Meia-Noite e Rubi) e cores dinâmicas extraídas da capa da faixa em reprodução com normalização de contraste.
- **Player Imersivo (`PlayerScreen`):** capa com animação de escala entre play e pause, barra de progresso sincronizada, dock inferior em pílula para Shuffle, Repeat, Saída de Áudio e Fila de Reprodução.
- **MiniPlayer Flutuante:** barra de controle persistente sobre todas as telas de navegação.
- **Descoberta e Organização:**
  - **Início (`HomeScreen`):** alternância rápida entre Álbuns, Artistas, Músicas e Gêneros, além de sugestão aleatória de faixa e descoberta de artista.
  - **Detalhes do Álbum (`AlbumDetailsScreen`):** cabeçalho dinâmico, listagem limpa de faixas e seção Mais deste artista.
  - **Detalhes do Artista (`ArtistDetailsScreen`):** agrupamento automático de álbuns em carrossel horizontal e listagem completa de faixas.
  - **Detalhes do Gênero (`GenreDetailsScreen`):** agrupamento de artistas dentro do gênero e reprodução direta por categoria.
  - **Busca (`SearchScreen`):** filtro instantâneo por título, artista e álbum.
  - **Favoritos e Sob Medida (`FavoritesScreen` / `PlaylistsScreen`):** gestão de músicas curtidas e playlists personalizadas locais.
  - **Métricas (`MetricsScreen`):** acompanhamento de tempo total ouvido, estilo preferido, faixa mais tocada, gráfico de frequência (`fl_chart`) e Top 5 clicável.

### Motor de Áudio

- **Reprodução em Segundo Plano:** integração entre `just_audio` e `audio_service` com controles na notificação e tela de bloqueio do Android.
- **Carregamento Atômico de Playlists:** inicialização direta na faixa selecionada (`initialIndex` + `autoPlay`), evitando dessincronização entre a tela e o player.
- **Shuffle e Fila Sincronizados:** mapeamento consistente entre `effectiveSequence` e `shuffleIndices`, garantindo que a fila exibida e a próxima faixa correspondam exatamente ao áudio em execução.
- **Tratamento de Arquivos Locais:** leitura segura via `AudioSource.file` (compatível com caminhos contendo espaços e caracteres especiais) e recuperação automática em caso de arquivos inacessíveis.
- **Persistência de Estado:** restauração automática da última faixa reproduzida ao reabrir o aplicativo.

## Stack Tecnológica

- **Framework:** Flutter (Dart)
- **Áudio e Mídia:** `just_audio`, `audio_service`, `on_audio_query`, `rxdart`
- **UI e Visualização:** `palette_generator`, `fl_chart`
- **Injeção de Dependência e Armazenamento:** `get_it`, `shared_preferences`, `sqflite`
- **Permissões:** `permission_handler`

## Estrutura do Projeto

```text
lib/
├── helpers/
│   └── color_helper.dart
├── models/
│   └── position_data.dart
├── screens/
│   ├── album_details_screen.dart
│   ├── artist_details_screen.dart
│   ├── favorites_screen.dart
│   ├── genre_details_screen.dart
│   ├── home_screen.dart
│   ├── metrics_screen.dart
│   ├── player_screen.dart
│   ├── playlists_screen.dart
│   ├── search_screen.dart
│   └── settings_screen.dart
├── services/
│   ├── audio_handler.dart
│   ├── metrics_manager.dart
│   ├── playlist_manager.dart
│   ├── service_locator.dart
│   └── settings_manager.dart
├── widgets/
│   ├── app_drawer.dart
│   ├── audio_progress_bar.dart
│   ├── favorite_button.dart
│   ├── glass_container.dart
│   ├── mini_player.dart
│   └── song_options_sheet.dart
└── main.dart
```

## Como Executar

### Pré-requisitos

- Flutter SDK instalado e configurado
- Dispositivo Android físico (com depuração USB ativada) ou emulador

### Passos

```bash
# Clone o repositório
git clone https://github.com/ianlucasalmeida/whale_music.git
cd whale_music

# Instale as dependências
flutter pub get

# Execute em modo debug
flutter run
```

### Gerar APK de Release

```bash
flutter clean
flutter pub get
flutter build apk --release
```

O APK gerado ficará disponível em `build/app/outputs/flutter-apk/app-release.apk`.

## Novidades da Versão 2.0.0

- Novo sistema visual em glassmorphism unificado em todas as telas e menus (`AppDrawer` e `SongOptionsSheet`).
- Adição das telas dedicadas de Artista e Gênero Musical.
- Refatoração completa do `MyAudioHandler` para corrigir falhas no modo aleatório, sincronização da fila e carregamento de faixas.
- Atualização do logo e ícone do aplicativo.

## Autor

Desenvolvido por Ian Lucas Almeida (github.com/ianlucasalmeida).