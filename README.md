<p align="center">
  <img src="assets/logo.png" alt="Whale Music Logo" width="150"/>
</p>

<h1 align="center">Whale Music</h1>

Um reprodutor de música local moderno, fluido e elegante desenvolvido em Flutter. Focado em performance, design *Glassmorphism* e integração nativa profunda com o ecossistema Android.

## Funcionalidades

* **Integração Nativa:** Controles de mídia sincronizados com a tela de bloqueio e notificações do sistema Android.
* **Sob Medida:** Criação, gerenciamento e exclusão de playlists personalizadas.
* **Favoritos:** Sistema de músicas curtidas com persistência de dados local.
* **Design Premium:** Interface baseada em Glassmorphism, com navegação responsiva e mini player flutuante integrado nativamente.
* **Alta Performance:** Listagens otimizadas com cache de imagens para garantir rolagem em 60 FPS.

## Tecnologias Utilizadas

* **[Flutter](https://flutter.dev/)** - Framework principal
* **[just_audio](https://pub.dev/packages/just_audio)** - Motor de reprodução de áudio
* **[audio_service](https://pub.dev/packages/audio_service)** - Gerenciamento de áudio em background e tela de bloqueio
* **[on_audio_query](https://pub.dev/packages/on_audio_query)** - Varredura e consulta de arquivos de áudio locais
* **[shared_preferences](https://pub.dev/packages/shared_preferences)** - Banco de dados local para Playlists e Favoritos

## Como Executar

Certifique-se de ter o Flutter instalado e configurado em seu ambiente.

```bash
# Clone o repositório
git clone [https://github.com/seu-usuario/whale_music.git](https://github.com/seu-usuario/whale_music.git)

# Entre na pasta do projeto
cd whale_music

# Instale as dependências
flutter pub get

# Execute o aplicativo
flutter run