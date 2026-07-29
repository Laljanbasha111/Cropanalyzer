import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:camera/camera.dart';

/// Service for preprocessing images before model inference
class ImagePreprocessingService {
  static const int defaultSize = 224;
  static const double defaultQuality = 85;

  /// Load image from file path
  static Future<img.Image?> loadImageFromPath(String path) async {
    try {
      print('📂 Loading image from path: $path');
      final file = File(path);

      if (!await file.exists()) {
        print('❌ File does not exist: $path');
        return null;
      }

      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image != null) {
        print('✅ Image loaded: ${image.width}x${image.height}');
      } else {
        print('❌ Failed to decode image');
      }

      return image;
    } catch (e) {
      print('❌ Error loading image from path: $e');
      return null;
    }
  }

  /// Load image from assets
  static Future<img.Image?> loadImageFromAssets(String assetPath) async {
    try {
      print('📦 Loading image from assets: $assetPath');
      final bytes = await rootBundle.load(assetPath);
      final image = img.decodeImage(bytes.buffer.asUint8List());

      if (image != null) {
        print('✅ Asset image loaded: ${image.width}x${image.height}');
      } else {
        print('❌ Failed to decode asset image');
      }

      return image;
    } catch (e) {
      print('❌ Error loading image from assets: $e');
      return null;
    }
  }

  /// Load image from bytes
  static img.Image? loadImageFromBytes(Uint8List bytes) {
    try {
      print('📦 Loading image from bytes (${bytes.length} bytes)');
      final image = img.decodeImage(bytes);

      if (image != null) {
        print('✅ Image loaded from bytes: ${image.width}x${image.height}');
      } else {
        print('❌ Failed to decode image from bytes');
      }

      return image;
    } catch (e) {
      print('❌ Error loading image from bytes: $e');
      return null;
    }
  }

  /// Convert CameraImage to img.Image
  static img.Image? convertCameraImage(CameraImage cameraImage) {
    try {
      print('📷 Converting camera image: ${cameraImage.width}x${cameraImage.height}');

      if (cameraImage.format.group == ImageFormatGroup.yuv420) {
        return _convertYUV420ToImage(cameraImage);
      } else if (cameraImage.format.group == ImageFormatGroup.bgra8888) {
        return _convertBGRA8888ToImage(cameraImage);
      } else if (cameraImage.format.group == ImageFormatGroup.jpeg) {
        return _convertJPEGToImage(cameraImage);
      }

      print('⚠️ Unsupported camera image format: ${cameraImage.format.group}');
      return null;
    } catch (e) {
      print('❌ Error converting camera image: $e');
      return null;
    }
  }

  /// Convert YUV420 to Image
  static img.Image _convertYUV420ToImage(CameraImage cameraImage) {
    final width = cameraImage.width;
    final height = cameraImage.height;

    final yPlane = cameraImage.planes[0];
    final uPlane = cameraImage.planes[1];
    final vPlane = cameraImage.planes[2];

    final image = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yIndex = y * yPlane.bytesPerRow + x;
        final uvIndex = (y ~/ 2) * uPlane.bytesPerRow + (x ~/ 2);

        final yValue = yPlane.bytes[yIndex];
        final uValue = uPlane.bytes[uvIndex];
        final vValue = vPlane.bytes[uvIndex];

        // YUV to RGB conversion
        final r = (yValue + 1.370705 * (vValue - 128)).clamp(0, 255).toInt();
        final g = (yValue - 0.337633 * (uValue - 128) - 0.698001 * (vValue - 128))
            .clamp(0, 255)
            .toInt();
        final b = (yValue + 1.732446 * (uValue - 128)).clamp(0, 255).toInt();

        image.setPixelRgba(x, y, r, g, b, 255);
      }
    }

    print('✅ YUV420 conversion complete');
    return image;
  }

  /// Convert BGRA8888 to Image
  static img.Image _convertBGRA8888ToImage(CameraImage cameraImage) {
    final bytes = cameraImage.planes[0].bytes;
    final image = img.Image.fromBytes(
      width: cameraImage.width,
      height: cameraImage.height,
      bytes: bytes.buffer,
      order: img.ChannelOrder.bgra,
    );

    print('✅ BGRA8888 conversion complete');
    return image;
  }

  /// Convert JPEG to Image
  static img.Image? _convertJPEGToImage(CameraImage cameraImage) {
    final bytes = cameraImage.planes[0].bytes;
    final image = img.decodeJpg(bytes);

    if (image != null) {
      print('✅ JPEG conversion complete');
    }
    return image;
  }

  /// Resize image to specific dimensions
  static img.Image resizeImage(
      img.Image image, {
        int width = defaultSize,
        int height = defaultSize,
        img.Interpolation interpolation = img.Interpolation.linear,
      }) {
    print('🔄 Resizing image: ${image.width}x${image.height} -> ${width}x$height');

    final resized = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: interpolation,
    );

    print('✅ Resize complete');
    return resized;
  }

  /// Crop image to square (center crop)
  static img.Image cropToSquare(img.Image image) {
    final size = image.width < image.height ? image.width : image.height;
    final x = (image.width - size) ~/ 2;
    final y = (image.height - size) ~/ 2;

    print('✂️ Cropping to square: ${size}x$size from position ($x, $y)');

    final cropped = img.copyCrop(image, x: x, y: y, width: size, height: size);

    print('✅ Crop complete');
    return cropped;
  }

  /// Normalize image (0-1 range)
  static List<List<List<double>>> normalizeImage(img.Image image) {
    print('🔢 Normalizing image to 0-1 range');

    return List.generate(
      image.height,
          (y) => List.generate(
        image.width,
            (x) {
          final pixel = image.getPixel(x, y);
          return [
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ];
        },
      ),
    );
  }

  /// Apply brightness adjustment
  static img.Image adjustBrightness(img.Image image, double factor) {
    print('☀️ Adjusting brightness: factor=$factor');
    return img.adjustColor(image, brightness: factor);
  }

  /// Apply contrast adjustment
  static img.Image adjustContrast(img.Image image, double factor) {
    print('🎨 Adjusting contrast: factor=$factor');
    return img.adjustColor(image, contrast: factor);
  }

  /// Apply saturation adjustment
  static img.Image adjustSaturation(img.Image image, double factor) {
    print('🌈 Adjusting saturation: factor=$factor');
    return img.adjustColor(image, saturation: factor);
  }

  /// Rotate image
  static img.Image rotateImage(img.Image image, int degrees) {
    print('🔄 Rotating image: $degrees degrees');

    if (degrees == 90) {
      return img.copyRotate(image, angle: 90);
    } else if (degrees == 180) {
      return img.copyRotate(image, angle: 180);
    } else if (degrees == 270) {
      return img.copyRotate(image, angle: 270);
    }

    print('⚠️ Invalid rotation angle, returning original image');
    return image;
  }

  /// Flip image horizontally
  static img.Image flipHorizontal(img.Image image) {
    print('↔️ Flipping image horizontally');
    return img.flipHorizontal(image);
  }

  /// Flip image vertically
  static img.Image flipVertical(img.Image image) {
    print('↕️ Flipping image vertically');
    return img.flipVertical(image);
  }

  /// Convert to grayscale
  static img.Image toGrayscale(img.Image image) {
    print('⚫ Converting to grayscale');
    return img.grayscale(image);
  }

  /// Apply Gaussian blur
  static img.Image applyBlur(img.Image image, {int radius = 3}) {
    print('🌫️ Applying Gaussian blur: radius=$radius');
    return img.gaussianBlur(image, radius: radius);
  }

  /// Full preprocessing pipeline for model input
  static img.Image preprocessForModel(
      img.Image image, {
        int targetSize = defaultSize,
        bool cropSquare = true,
        double brightness = 1.0,
        double contrast = 1.0,
        double saturation = 1.0,
        int? rotation,
        bool flipH = false,
        bool flipV = false,
      }) {
    print('🔧 Starting full preprocessing pipeline...');

    var processed = image;

    // Crop to square if needed
    if (cropSquare && image.width != image.height) {
      processed = cropToSquare(processed);
    }

    // Resize to target size
    if (processed.width != targetSize || processed.height != targetSize) {
      processed = resizeImage(processed, width: targetSize, height: targetSize);
    }

    // Apply rotation
    if (rotation != null && rotation != 0) {
      processed = rotateImage(processed, rotation);
    }

    // Apply flips
    if (flipH) {
      processed = flipHorizontal(processed);
    }
    if (flipV) {
      processed = flipVertical(processed);
    }

    // Apply color adjustments
    if (brightness != 1.0 || contrast != 1.0 || saturation != 1.0) {
      processed = img.adjustColor(
        processed,
        brightness: brightness,
        contrast: contrast,
        saturation: saturation,
      );
    }

    print('✅ Preprocessing pipeline complete');
    return processed;
  }

  /// Save image to file
  static Future<File> saveImage(img.Image image, String path, {int quality = 85}) async {
    print('💾 Saving image to: $path');

    final bytes = img.encodeJpg(image, quality: quality);
    final file = File(path);
    await file.writeAsBytes(bytes);

    print('✅ Image saved successfully');
    return file;
  }

  /// Convert image to bytes
  static Uint8List imageToBytes(img.Image image, {int quality = 85}) {
    print('📦 Converting image to bytes (quality=$quality)');
    return Uint8List.fromList(img.encodeJpg(image, quality: quality));
  }

  /// Convert image to PNG bytes
  static Uint8List imageToPngBytes(img.Image image) {
    print('📦 Converting image to PNG bytes');
    return Uint8List.fromList(img.encodePng(image));
  }

  /// Get image dimensions
  static Map<String, int> getImageDimensions(img.Image image) {
    return {
      'width': image.width,
      'height': image.height,
    };
  }

  /// Check if image needs preprocessing
  static bool needsPreprocessing(img.Image image, int targetSize) {
    return image.width != targetSize || image.height != targetSize;
  }

  /// Get image aspect ratio
  static double getAspectRatio(img.Image image) {
    return image.width / image.height;
  }

  /// Check if image is square
  static bool isSquare(img.Image image) {
    return image.width == image.height;
  }

  /// Get image info
  static Map<String, dynamic> getImageInfo(img.Image image) {
    return {
      'width': image.width,
      'height': image.height,
      'aspect_ratio': getAspectRatio(image),
      'is_square': isSquare(image),
      'num_channels': image.numChannels,
    };
  }

  /// Print image info
  static void printImageInfo(img.Image image, {String? label}) {
    final info = getImageInfo(image);
    print('📊 Image Info${label != null ? " ($label)" : ""}:');
    info.forEach((key, value) {
      print('   $key: $value');
    });
  }
}

