import 'dart:typed_data';

import 'package:image/image.dart' as img;

class StrippedImageResult {
  const StrippedImageResult({
    required this.bytes,
    required this.originalSizeBytes,
    required this.strippedSizeBytes,
    required this.success,
    required this.message,
  });

  final Uint8List bytes;
  final int originalSizeBytes;
  final int strippedSizeBytes;
  final bool success;
  final String message;
}

/// Strips EXIF, GPS, and camera metadata from review photos by decoding pixels
/// into a fresh image buffer and re-encoding cleanly to JPEG.
class MetadataStripperService {
  const MetadataStripperService();

  StrippedImageResult stripMetadata(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      return StrippedImageResult(
        bytes: Uint8List(0),
        originalSizeBytes: rawBytes.length,
        strippedSizeBytes: 0,
        success: false,
        message: 'Unsupported or unreadable image format.',
      );
    }

    // Create a clean image copy with no EXIF/GPS/IPTC/XMP container metadata.
    final clean = img.Image.from(decoded);
    clean.exif.clear();
    final encoded = Uint8List.fromList(img.encodeJpg(clean, quality: 82));

    return StrippedImageResult(
      bytes: encoded,
      originalSizeBytes: rawBytes.length,
      strippedSizeBytes: encoded.length,
      success: true,
      message: 'Image re-encoded without EXIF/GPS metadata.',
    );
  }
}
