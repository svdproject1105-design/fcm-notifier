import 'package:cloud_firestore/cloud_firestore.dart';

class UserListData {
  final String name;
  final String email;
  final String id;
  late  String lastMessage;
  late  String timestamp;
  late  String typingTo;
  late  String fcmToken;
  late  bool isRead;
  late  int  unreadCount;
  // final DateTime timestamp;


  UserListData({
    required this.name,
    required this.email,
     this.lastMessage ="",
     this.timestamp ="",
     this.fcmToken ="",
     this.typingTo ="",
     this.unreadCount =0,
     this.isRead = false,
    // required this.timestamp,
    required this.id,
  });

  factory UserListData.fromMap(Map<String, dynamic> data) {
    return UserListData(
      name: data['name'] ?? '',
      id: data['uid'] ?? "0",
      email: data['email'] ?? '',
      fcmToken: data['fcmToken'] ?? '',
      typingTo: data['typingTo'] ?? '',
      isRead: data['isRead'] ?? false,
      // timestamp: data['timestamp'] ?? '',
      timestamp: data['timestamp']  ?? '',
    );
  }

  factory UserListData.fromSnapshot(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    data['uid'] = doc.id;
    return UserListData.fromMap(data);
  }
}