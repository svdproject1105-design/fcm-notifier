import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutterchatapp/Method/Methods.dart';
import 'package:flutterchatapp/authentication/CreateAccount.dart';
import 'package:flutterchatapp/controller/chat_controller.dart';
import 'package:flutterchatapp/model/user_list_model.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../main.dart';
import 'chat_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({
    super.key,
  });

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _token;
  String _lastMessage = 'Loading...'; // Initial state

  final ChatController ctrl = Get.isRegistered<ChatController>()
      ? Get.find<ChatController>()
      : Get.put(ChatController());

  @override
  void initState() {
    super.initState();
    getToken();
    saveDeviceToken(_auth.currentUser!.uid);
    setupInteractedMessage();
  }

  Future<void> getToken() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');
      _token = await messaging.getToken();

      print('Registration Token: $_token');
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
      print('User granted provisional permission');
    } else {
      print('User declined or has not granted permission');
    }
  }


  Future<void> saveDeviceToken(String userId) async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    String? token = await messaging.getToken();
    print("token=> ${token}");
    if (token != null) {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'fcmToken': token,
      });
    }
  }

  void setupInteractedMessage() {
    // Foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("Message received: ${message.notification?.title}");

      // Show notification with flutter_local_notifications
      const AndroidNotificationDetails androidDetails =
      AndroidNotificationDetails(
        'channel_id',
        'channel_name',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
      );

      const NotificationDetails platformDetails =
      NotificationDetails(android: androidDetails);

      flutterLocalNotificationsPlugin.show(
        0,
        message.notification?.title,
        message.notification?.body,
        platformDetails,
        payload: message.data['route'] ?? '',
      );
    });

    // When app opened via notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("App opened from notification: ${message.data}");
      // Example: navigate to a screen
      if (message.data['route'] == '/chat') {
        // Navigator.pushNamed(context, '/chat');
      }
    });
  }


/*  void _setupForegroundMessageListener() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');

      if (message.notification != null) {
        print(
            'Message also contained a notification: ${message.notification?.title}');
        // You can display a custom in-app notification here using a Flutter widget
        // For example, using a SnackBar or a custom dialog.
      }
    });
  }*/

/*// ... inside your _ChatScreenState initState:

  void _setupInitialMessageHandler() async {
    RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }

    // Also handle when the app is in the background and user taps the notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }

  void _handleMessage(RemoteMessage message) {
    print('Message opened from notification: ${message.data}');
    // Navigate to the specific chat screen based on the data in the notification
    if (message.data.containsKey('chatId')) {
      // Navigator.push(
      //   context,
      //   MaterialPageRoute(
      //     builder: (context) => ChatDetailScreen(chatId: message.data['chatId']),
      //   ),
      // );
    }
  }*/

  Future<bool> _onWillPop() async {
    if (ctrl.isMultiSelectMode.value) {
      ctrl.isMultiSelectMode.value = false;
      ctrl.selectedUserIds.clear();
      return false;
    }
    return true; // exit screen
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
          backgroundColor: Colors.white,
          floatingActionButton: FloatingActionButton(
            backgroundColor: Colors.green,
            onPressed: () {
              Get.to(CreateAccount());
              // Get.to(AuthenticationScreen());
            },
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(13))),
            child: Icon(
              Icons.chat_outlined,
              color: Colors.white,
            ),
          ),
          appBar: AppBar(
            actions: [
              Obx(()=> Visibility(visible: ctrl.selectedUserIds.isNotEmpty,
                child: IconButton(
                  onPressed: () {

                  },
                  icon: Icon(Icons.delete)),)),

              IconButton(
                  onPressed: () {
                    logOut(context);
                  },
                  icon: Icon(Icons.logout))
            ],
            title: Obx(()=> Text(ctrl.selectedUserIds.isNotEmpty ?  "${ctrl.selectedUserIds.length}" :
            "Chat & Chat",
            )),
            backgroundColor: Colors.white,
            automaticallyImplyLeading: ctrl.selectedUserIds.isNotEmpty ? true : false,
          ),
          body: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('users').snapshots(),
              // Assuming you store user info in 'users' collection
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Something went wrong'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                // final users = snapshot.data!.docs.where((doc) => doc.id != _auth.currentUser!.uid).toList();

                ctrl.userDataList.clear();
                List<UserListData> userListData = snapshot.data!.docs
                    .map((doc) => UserListData.fromSnapshot(doc))
                    .toList();

                ctrl.userDataList.addAll(userListData);
                if (ctrl.userDataList.isNotEmpty) {
                  getLastMessages();
                }
                return Obx(() => ctrl.userDataList.isNotEmpty
                    ? ListView.builder(
                        itemCount: userListData.length,
                        itemBuilder: (context, indexs) {
                          return Obx(() => GestureDetector(
                                onLongPress: () {
                                  ctrl.isMultiSelectMode.value = true;
                                  ctrl.selectedUserIds
                                      .add(ctrl.userDataList[indexs].id);
                                },
                                // child: _buildUserListItem(userListData[index],user.id),
                                child: Visibility(
                                    visible: ctrl.userDataList[indexs].id !=
                                        _auth.currentUser!.uid,
                                    child: userListItem(
                                        index: indexs, userList: userListData)),
                              ));
                        },
                      )
                    : SizedBox());
              })),
    );
  }

  String getChatRoomId(String user1Id, String user2Id) {
    List<String> ids = [user1Id, user2Id];
    ids.sort();
    return ids.join("_");
  }

  /*Widget _buildUserListItem(userData,String id) {
    return InkWell(
      onTap: () {
        if (ctrl.isMultiSelectMode.value) {
          if (ctrl.selectedUserIds.contains(userData['uid'])) {
            ctrl.selectedUserIds.remove(userData['uid']);
            if (ctrl.selectedUserIds.isEmpty) {
              ctrl.isMultiSelectMode.value = false;
            }
          } else {
            ctrl.selectedUserIds.add(userData['uid']);
          }
          // setState(() {});
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(username: userData?['name'],
                receiverUserId: id,
              ),
            ),
          );
          print('Single tap on ${userData['name']}');
          // Handle single tap action
        }
      },
      child: Container(
        color: ctrl.selectedUserIds.contains(userData['uid']) ? Colors.green.withOpacity(0.3) : null,
        child: ListTile(
          leading: CircleAvatar(child: Text(userData['name'][0])),
          title: Text(userData['name']),
          subtitle: Text( "${userData['email']}"),
          trailing: ctrl.isMultiSelectMode.value
              ? Checkbox(
            value: ctrl.selectedUserIds.contains(userData['uid']),
            onChanged: (bool? value) {
              if (value == true) {
                ctrl.selectedUserIds.add(userData['uid']);
              } else {
                ctrl.selectedUserIds.remove(userData['uid']);
                if (ctrl.selectedUserIds.isEmpty) {
                  ctrl.isMultiSelectMode.value = false;
                }
              }
              // setState(() {
              //
              // });
            },
          )
              : null,
        ),
      ),
    );
  }*/

  Widget userListItem(
      {required int index, required List<UserListData> userList}) {
    return InkWell(
      onTap: () async {
        if (ctrl.isMultiSelectMode.value) {
          if (ctrl.selectedUserIds.contains(userList[index].id)) {
            ctrl.selectedUserIds.remove(userList[index].id);
            if (ctrl.selectedUserIds.isEmpty) {
              ctrl.isMultiSelectMode.value = false;
            }
          } else {
            ctrl.selectedUserIds.add(userList[index].id);
            print("uu=> ${ctrl.selectedUserIds}");
          }
        } else {
          final chatRoomId =
          getChatRoomId(_auth.currentUser!.uid, userList[index].id);

          final updated = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) =>  ChatScreen(userToken: userList[index].fcmToken,
              chatID: chatRoomId,
              currentUserID: _auth.currentUser!.uid,
              username: userList[index].name,
              receiverUserId: userList[index].id,
            )),
          );
            print("uop=> ${updated}");
          if (updated == true) {
            getLastMessages();

          }
          print('Single tap on ${userList[index].name}');
          // Handle single tap action
        }
      },
      child: Container(
          color: ctrl.selectedUserIds.contains(userList[index].id)
              ? Colors.green.withOpacity(0.3)
              : null,
          child: _customCard(index: index, userList: userList)
          ),
    );
  }

  Widget _customCard(
      {required int index, required List<UserListData> userList}) {
    return Row(
      spacing: 8,
      children: [
        Container(
          width: Get.width * 0.20,
          height: Get.width * 0.20,
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: Colors.transparent, width: 10),
            borderRadius: BorderRadius.circular(15),
          ),
          child: CircleAvatar(
            maxRadius: 25,
            minRadius: 25,
            child: Text(
              userList[index].name[0],
              style: TextStyle(fontSize: 18),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Padding(
                          padding: const EdgeInsets.only(bottom: 5, top: 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    maxLines: 1,
                                    userList[index].name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.black,
                                    ),
                                  ),
                                  Text(
                                    userList[index].timestamp,
                                    style: TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Visibility(visible:  userList[index].typingTo.isNotEmpty,replacement: Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      right: 4,
                                    ),
                                    child: Text(
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                      userList[index].lastMessage, 
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ),child: Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      right: 4,
                                    ),
                                    child: Text(
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                      "Typing... ",
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),),
                                  Obx(()=>Visibility(visible: ctrl.userDataList[index].unreadCount>0,
                                    child: CircleAvatar(
                                      radius: 12,
                                      backgroundColor: Colors.green,
                                      child: Text(userList[index].unreadCount.toString(),
                                        style: const TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                    ),
                                  ))
                                ],
                              )
                            ],
                          )),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )
        ,
      ],
    );
  }

 // Todo : Get unread count

  Future<void> getUnreadCount({required int index, required List<UserListData> userList}) async {
    final chatRoomId = getChatRoomId(_auth.currentUser!.uid, userList[index].id);
    QuerySnapshot querySnapshot = await  FirebaseFirestore.instance
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .where('receiverId', isEqualTo: _auth.currentUser!.uid)
        .where('isRead', isEqualTo: false).get();
    if (querySnapshot.docs.isNotEmpty){
      ctrl.userDataList[index].unreadCount = querySnapshot.docs.length;
      ctrl.userDataList.refresh();
      // userList[index].unreadCount = querySnapshot.docs.length;
    }else{
      ctrl.userDataList[index].unreadCount =0;
      ctrl.userDataList.refresh();
    }
  }

// Todo : last message
  Future<void> getLastMessage(
      {required int index, required List<UserListData> userList}) async {
    final chatRoomId =
        getChatRoomId(_auth.currentUser!.uid, userList[index].id);
    // print("roomId=> ${chatRoomId}");
    try {
      // 1. Get the messages collection for the specific chat room, ordered by timestamp.
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .orderBy('timestamp',
              descending: true) // Order by timestamp, descending
          .limit(1) // Limit the result to the last message.
          .get();

      // 2. Check if there are any messages.
      if (querySnapshot.docs.isNotEmpty) {
        // 3. Get the last message.
        final lastMessageDoc = querySnapshot.docs.first;
        final messageData = lastMessageDoc.data() as Map<String, dynamic>;
        print("messageData=> ${messageData}");
        _lastMessage = messageData['text'] ?? "";

        ctrl.userDataList[index].lastMessage = _lastMessage;

        Timestamp timestamp = messageData['timestamp'];
        String formattedDate =
            DateFormat('dd-MM-yy').format(timestamp.toDate());
        ctrl.userDataList[index].timestamp = formattedDate;
        ctrl.userDataList.refresh();
      } else {
        userList[index].lastMessage = "";
      }
    } catch (e) {
      userList[index].lastMessage = "";
      print('Error getting last message: $e'); // Log the error
    }
  }

  void getLastMessages() {
    for (int i = 0; i < ctrl.userDataList.length; i++) {
      getLastMessage(userList: ctrl.userDataList, index: i);
      getUnreadCount(userList: ctrl.userDataList, index: i);
    }
    // ctrl.userDataList.refresh();
  }
}
