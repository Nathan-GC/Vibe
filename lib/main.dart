import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry, kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'core/audio_engine/playlist_audio_handler.dart';
import 'core/networking/dev_http_overrides.dart';
import 'core/theme/global_theme/global_theme.dart';
import 'features/onboarding/presentation/legal_consent.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHooks();
  if (kDebugMode) {
    HttpOverrides.global = DevHttpOverrides();
  }

  // La licence SIL OFL 1.1 de la police Outfit (assets/fonts/) doit
  // accompagner ses fichiers.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Outfit (police)'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  // Un seul conteneur, partagé entre le handler audio_service (créé ici, hors
  // de l'arbre de widgets) et le reste de l'app (voir UncontrolledProviderScope
  // ci-dessous) — le handler pilote ainsi le même PlayerController que l'UI,
  // sans second moteur `just_audio` ni duplication de la logique de Queue.
  final ProviderContainer container = ProviderContainer(observers: const [ErrorJournalObserver()]);

  // Mode et couleur lus avant la première image : sans eux, l'app s'ouvrait en
  // vert puis fondait vers la couleur choisie.
  await runStartupStep('réglages', () => restoreThemePreferences(container));

  // Conditions en vigueur acceptées avant tout le reste (premier lancement ou
  // mise à jour) : lecteur, notification média et réseau attendent jusque-là.
  await runLegalConsentGate(container);

  // L'interface d'abord : ni le service audio ni les tâches de fond ne doivent
  // retarder ou bloquer le lancement.
  runApp(UncontrolledProviderScope(container: container, child: const PlaylistApp()));

  // Notification média persistante (lecture en fond, écran verrouillé) —
  // Attention, `notificationColor` est fixé une fois pour toutes ici : l'API
  // Android ne permet pas de la reteindre dynamiquement selon la Vibe active
  // en cours de lecture (voir PlaylistAudioHandler).
  //
  // Service de premier plan (et son wakelock, voir AndroidManifest.xml) : actif
  // pendant la lecture et pendant une interruption (appel, assistant : voir
  // PlaylistAudioHandler), quitté à chaque vraie pause.
  // `androidStopForegroundOnPause` garde pour cela sa valeur par défaut
  // (`true`) ; à `false`, le téléphone resterait éveillé toute la pause, et
  // `audio_service` refuse de toute façon ce réglage avec
  // `androidNotificationOngoing: true`.
  //
  // `artDownscale*` (Lot 1.1) : sans eux, la pochette de CHAQUE piste était
  // décodée en pleine résolution (1000 à 3000 px, 4 à 36 Mo) dans le tas
  // Java du service, pour une simple vignette de notification.
  startServices(
    audioService: () => AudioService.init(
      builder: () => PlaylistAudioHandler(container),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.vibeplayer.app.channel.audio',
        androidNotificationChannelName: 'Lecture audio',
        androidNotificationOngoing: true,
        // Une silhouette : Android ne garde que les contours d'une icône de
        // notification, celle de l'app y devenait un carré plein.
        androidNotificationIcon: 'drawable/ic_stat_vibe',
        notificationColor: Color(0xFF673AB7),
        artDownscaleWidth: 512,
        artDownscaleHeight: 512,
      ),
    ),
    backgroundTasks: bootstrap,
  );
}
