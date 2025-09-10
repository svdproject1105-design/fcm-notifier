import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String text;
  final String senderId;
  final String receiverId;
  final String id;
  final DateTime timestamp;
  late  bool isRead;


  ChatMessage({
    required this.text,
    required this.senderId,
    required this.receiverId,
    required this.timestamp,
    required this.id,
    this.isRead = false,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> data) {
    return ChatMessage(
      text: data['text'] ?? '',
      id: data['id'] ?? "0",
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      isRead: data['isRead'] ?? false,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  factory ChatMessage.fromSnapshot(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    data['id'] = doc.id;
    return ChatMessage.fromMap(data);
  }
}
