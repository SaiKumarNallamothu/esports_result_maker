import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'ad_service.dart';

/// Lets the user pick a logo and keeps a copy with the app's own files. The
/// gallery hands over a cached file that the system is free to delete.
Future<String?> pickLogo() async {
  final picked = await AdService.duringExternalFlow(
    () => ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 800,
      maxHeight: 800,
    ),
  );
  if (picked == null) return null;
  final documents = await getApplicationDocumentsDirectory();
  final folder = await Directory('${documents.path}/logos').create();
  final dot = picked.path.lastIndexOf('.');
  final extension = dot > picked.path.lastIndexOf('/') ? picked.path.substring(dot) : '';
  final copy = '${folder.path}/${DateTime.now().microsecondsSinceEpoch}$extension';
  await File(picked.path).copy(copy);
  return copy;
}
