import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

final workspaceImageServiceProvider = Provider<WorkspaceImageService>(
  (_) => WorkspaceImageService(),
);

class WorkspaceImageService {
  final ImagePicker _picker = ImagePicker();

  Future<String?> pick(ImageSource source, String slot) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (image == null) return null;
      final directory = await getApplicationDocumentsDirectory();
      final images = Directory(
        '${directory.path}${Platform.pathSeparator}workspace_images',
      );
      if (!await images.exists()) await images.create(recursive: true);
      final dot = image.path.lastIndexOf('.');
      final extension = dot == -1 ? '.jpg' : image.path.substring(dot);
      final target =
          '${images.path}${Platform.pathSeparator}${slot}_${DateTime.now().microsecondsSinceEpoch}$extension';
      return (await File(image.path).copy(target)).path;
    } on Object {
      return null;
    }
  }
}
