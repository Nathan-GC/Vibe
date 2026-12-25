import 'dart:ui';

import 'package:vibe_media/vibe_media.dart';

/// Adresse `content://` ou `file://` de la vidéo choisie dans la galerie, `null` si on y renonce.
Future<String?> chooseVideo() => VibeMedia.pickVideo();

/// Une vidéo de fond tourne en boucle derrière les boutons : trente secondes suffisent.
const Duration kMaxClip = Duration(seconds: 30);
const Duration kMinClip = Duration(seconds: 1);

/// La taille de l'écran, 1 080 px de large au plus : au-delà, chaque image coûte plus cher à décoder pour une différence
/// qui ne se voit pas derrière les boutons.
Size videoTarget(Size screen) => screen.width <= 1080 ? screen : screen * (1080 / screen.width);

/// 0,12 bit par pixel à 30 images par seconde, le débit que YouTube conseille en 1080p : environ 9 Mb/s plein écran, là
/// où un téléphone filme à 50 ou 100 Mb/s.
int videoBitrate(Size size) => (size.width * size.height * 30 * 0.12).round();

/// Poids attendu d'un extrait, en octets.
int clipBytes(Size size, Duration length) => videoBitrate(size) * length.inMilliseconds ~/ 8000;

/// Conversion d'une vidéo de fond. Une classe, pour la remplacer en test.
class VideoConverter {
  const VideoConverter();

  /// Écrit dans [output] l'extrait de [source] (adresse `content://` ou `file://`) entre [start] et [end], réduit à
  /// [crop] (de 0 à 1) puis à [size]. `false` : arrêtée par [cancel]. Lève une exception si le téléphone n'y arrive pas.
  Future<bool> convert({
    required String source,
    required String output,
    required Rect crop,
    required Size size,
    required Duration start,
    required Duration end,
    required void Function(double progress) onProgress,
  }) =>
      VibeMedia.exportVideo(
        source: source,
        output: output,
        crop: crop,
        width: size.width.round(),
        height: size.height.round(),
        start: start,
        end: end,
        bitrate: videoBitrate(size),
        onProgress: onProgress,
      );

  Future<void> cancel() => VibeMedia.cancelExport();
}
