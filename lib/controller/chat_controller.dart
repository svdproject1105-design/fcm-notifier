import 'dart:convert';

import 'package:flutterchatapp/Method/common_file_image_picker.dart';
import 'package:flutterchatapp/model/user_list_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class ChatController extends GetxController{

  Rx<ImgInfo> selectedFile = ImgInfo(name: "No File Choosen !").obs;
  RxBool isLongPress = false.obs;

  RxBool isLongPressUse = false.obs;
  RxInt selectedNo = 0.obs;

  RxList<UserListData> userDataList = <UserListData>[].obs;
  RxSet<String> selectedUserIds = <String>{}.obs;
  RxSet<String> selectedUserMessageIds = <String>{}.obs;
  RxBool isMultiSelectMode = false.obs;
  RxBool isMultiSelectChatMessageMode = false.obs;
  // Set<String> selectedUserIds = <String>{};


  // Future<void> selectDocument() async {
  //   selectedFile.value = await CommonPicker.chooseFile();
  //   print("byte=> ${selectedFile.value.forUploadByte}");
  // }


  Future<void> sendNotification(String token, String title, String body) async {
    final response = await http.post(
      Uri.parse("https://send-notification.jivarajaniharshil069.workers.dev/"),
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "token": token,
        "title": title,
        "body": body,
      }),
    );

    if (response.statusCode == 200) {
      print("Notification sent!");
    } else {
      print("Failed to send: ${response.body}");
    }
  }

}