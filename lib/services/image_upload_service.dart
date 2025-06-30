import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

class ImageUploadService {
  final ImagePicker _imagePicker = ImagePicker();
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<File?> pickAndCompressImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image != null) {
        final File imageFile = File(image.path);
        final Directory tempDir = await getTemporaryDirectory();
        final String targetPath = path.join(
          tempDir.path,
          'meet_image_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );

        final result = await FlutterImageCompress.compressAndGetFile(
          imageFile.path,
          targetPath,
          quality: 85,
          minWidth: 1200,
          minHeight: 1200,
        );

        return result != null ? File(result.path) : null;
      }
    } catch (e) {
      print('Error picking image: $e');
      throw Exception('Failed to pick image: $e');
    }
    return null;
  }

  Future<String?> uploadMeetCoverImage(String meetId, File imageFile) async {
    try {
      final fileExt = path.extension(imageFile.path);
      final fileName = 'meet_covers/${meetId}_${DateTime.now().millisecondsSinceEpoch}$fileExt';
      final bytes = await imageFile.readAsBytes();
      
      await _supabase.storage
          .from('meet-images')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              cacheControl: '3600',
              upsert: false,
            ),
          );
      
      final imageUrl = _supabase.storage
          .from('meet-images')
          .getPublicUrl(fileName);
          
      print('Image uploaded successfully: $imageUrl');
      return imageUrl;
    } catch (e) {
      print('Error uploading image: $e');
      throw Exception('Failed to upload image: $e');
    }
  }
}
