import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';

class UploadService {
  Future<String?> uploadImage(XFile file) async {
    try {
      final formData = FormData.fromMap({
        'image': await MultipartFile.fromBytes(
          await file.readAsBytes(),
          filename: file.name.isNotEmpty ? file.name : 'upload.jpg',
        ),
      });

      final dio = Dio(
        BaseOptions(
          baseUrl: ApiService.baseUrl,
          headers: {
            if (ApiService.authToken != null)
              'Authorization': 'Bearer ${ApiService.authToken}',
          },
        ),
      );

      final response = await dio.post('/upload', data: formData);

      if (response.statusCode == 200) {
        // Backend returns { url: "...", ... }
        return response.data['url'];
      }
      return null;
    } catch (e) {
      print('Upload Error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> uploadImageWithDetails(XFile file) async {
    try {
      final int originalSize = await file.length();

      final url = await uploadImage(file);

      if (url != null) {
        return {
          'url': url,
          'originalSize': originalSize,
          'compressedSize':
              originalSize, // R2 doesn't compress on upload like Cloudinary, so same size
        };
      }
      return null;
    } catch (e) {
      print('Upload Error: $e');
      return null;
    }
  }
}
