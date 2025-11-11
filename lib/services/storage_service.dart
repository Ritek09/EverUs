import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Upload image to Firebase Storage
  Future<String?> uploadImage(XFile imageFile, String userId) async {
    try {
      // Create reference to storage location
      Reference ref = _storage
          .ref()
          .child('user_images')
          .child(userId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      // Upload file
      UploadTask uploadTask = ref.putData(await imageFile.readAsBytes());

      // Wait for upload to complete
      TaskSnapshot snapshot = await uploadTask;

      // Get download URL
      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  // Pick image from gallery
  Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 80,
      );
      return image;
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }

  // Upload multiple images
  Future<List<String>> uploadMultipleImages(List<XFile> images, String userId) async {
    List<String> uploadedUrls = [];

    for (var image in images) {
      String? url = await uploadImage(image, userId);
      if (url != null) {
        uploadedUrls.add(url);
      }
    }

    return uploadedUrls;
  }
}