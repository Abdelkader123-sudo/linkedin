import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';

import 'canaux.dart';

class NativeOfflineTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _NativeTileImageProvider(getTileUrl(coordinates, options));
}

@immutable
class _NativeTileImageProvider extends ImageProvider<_NativeTileImageProvider> {
  const _NativeTileImageProvider(this.url);

  final String url;

  @override
  ImageStreamCompleter loadImage(
    _NativeTileImageProvider key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _charger(decode),
    scale: 1,
    debugLabel: url,
  );

  Future<Codec> _charger(ImageDecoderCallback decode) async {
    final bytes = await CanauxNatifs.chargerTuileCarteHorsLigne(url);
    final contenu = bytes ?? TileProvider.transparentImage;
    return decode(await ImmutableBuffer.fromUint8List(contenu));
  }

  @override
  SynchronousFuture<_NativeTileImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) => SynchronousFuture(this);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _NativeTileImageProvider && url == other.url;

  @override
  int get hashCode => url.hashCode;
}
