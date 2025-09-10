import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';

import 'package:image_picker/image_picker.dart';

import 'package:path_provider/path_provider.dart';

class CommonPicker {
  // todo : imagePicker method

  static final ImagePicker _picker = ImagePicker();

  static Future<File?> openFileFromBase64String(
      {String base64String = '', String fileName = ''}) async {
    try {
      var bytes = base64Decode(base64String);
      final output = await getTemporaryDirectory();
      final name = "${DateTime.now().microsecondsSinceEpoch}.pdf";
      var fNm = fileName.trim().isEmpty ? name : fileName;
      final file = File("${output.path}/$fNm");
      await file.writeAsBytes(bytes.buffer.asUint8List());
      return file;
    } catch (e) {
      // showToast(message: "Failed To Load ", type: Toast.error);
      return null;
    }
  }

  static Future<ImgInfo> selectImage({int i = 0}) async {
    var source = [ImageSource.gallery, ImageSource.camera];
    var pickedFile = await _picker.pickImage(
        source: source[i], preferredCameraDevice: CameraDevice.rear);
    if (pickedFile != null) {
      String ext = pickedFile.path.split('/').last.split('.').last;
      final name = "Document_${DateTime.now().microsecondsSinceEpoch}.$ext";
      File createdFile = File(pickedFile.path);
      File fileBytes = File(pickedFile.path);
      final imgByte = fileBytes.readAsBytesSync();
      final String base64 = base64Encode(imgByte);
      final bytes = fileBytes.readAsBytesSync().lengthInBytes;
      final kb = bytes / 1024;
      final mb = kb / 1024;
      if (mb <= 8) {
        return ImgInfo(
            path: pickedFile.path,
            name: name,
            ext: ext,
            file: createdFile,
            forUploadByte: base64);
      } else {
        // showToast(
        //     message: "Please Reselect File Size More then 8 MB",
        //     type: Toast.error);
        return ImgInfo(name: "No File Chosen!");
      }
    } else {
      return ImgInfo(name: "No File Chosen!");
    }
  }

  // Todo : choose pdf or images
  static Future<ImgInfo> chooseFile({double fileSizeinMB = 8}) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom, allowedExtensions: ['jpg', 'pdf', 'doc']);

      if (result != null) {
        if (result.files.isEmpty) {
          return ImgInfo(name: "No File Chosen!");
        }
        var pickedFile = result.files.first;
        String ext = pickedFile.path != null
            ? pickedFile.path!.split('/').last.split('.').last
            : "";
        final name = "000${DateTime.now().microsecondsSinceEpoch}.$ext";
        File createdFile = File(pickedFile.path!);
        File fileBytes = File(pickedFile.path!);

        final imgByte = fileBytes.readAsBytesSync();
        final String base64 = base64Encode(imgByte);
        final bytes = fileBytes.readAsBytesSync().lengthInBytes;
        final kb = bytes / 1024;
        final mb = kb / 1024;
        print("by=> ${bytes}");
        if (mb <= fileSizeinMB) {
          return ImgInfo(
              path: pickedFile.path,
              name: name,
              ext: ext,
              file: createdFile,
              forUploadByte: base64);
        } else {
          // showToast(
          //     message: "Please Reselect File Size Less then $fileSizeinMB MB",
          //     type: Toast.info);
          return ImgInfo(name: "No File Chosen!");
        }
      } else {
        return ImgInfo(name: "No File Chosen!");
      }
    } catch (error) {
      return ImgInfo(name: "No File Chosen!");
    }
  }


  // static Future<void> openFile({required String filePath}) async {
  //   try {
  //     OpenFilex.open(filePath);
  //   } catch (e) {
  //     return;
  //   }
  // }
}

class ImgInfo {
  File? file;
  late String name;
  String? ext;
  int? size;
  String? path;
  String? forUploadByte;

  ImgInfo(
      {this.file,
      this.name = "",
      this.ext,
      this.size,
      this.path,
      this.forUploadByte});
}
