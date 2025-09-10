import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutterchatapp/controller/chat_controller.dart';
import 'package:flutterchatapp/model/chat_message_model.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class ChatScreen extends StatefulWidget {
  final String receiverUserId;
  final String username;
  final String chatID;
  final String currentUserID;
  final String userToken;

  const ChatScreen({super.key, required this.receiverUserId, required this.username, required this.chatID, required this.currentUserID, required this.userToken});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatController ctrl = Get.isRegistered<ChatController>()
      ? Get.find<ChatController>()
      : Get.put(ChatController());
  final TextEditingController _messageController = TextEditingController();
  ScrollController scrollController =  ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Timer? _typingTimer;
  String getChatRoomId(String user1Id, String user2Id) {
    List<String> ids = [user1Id, user2Id];
    ids.sort();
    return ids.join("_");
  }

  void _sendMessage(
      {String? text, String? imageUrl, String? documentUrl}) async {
    final currentUser = _auth.currentUser;
    if (currentUser != null && (text != null && text.isNotEmpty) ||
        imageUrl != null || documentUrl != null) {
      final chatRoomId = getChatRoomId(currentUser!.uid, widget.receiverUserId);
      await _firestore.collection('chats').doc(chatRoomId).collection(
          'messages').add({
        'isRead': false,
        'senderId': currentUser.uid,
        'receiverId': widget.receiverUserId,
        'text': text,
        'imageUrl': imageUrl,
        'documentUrl': documentUrl,
        'timestamp': Timestamp.now(),
      });
      _messageController.clear();
    }

  }

  void setTyping(bool isTyping) {
    final currentUser = _auth.currentUser;
    _firestore.collection('users').doc(currentUser!.uid).update({
      'typingTo': isTyping ? widget.receiverUserId : '',
    });

    _typingTimer?.cancel();
    if (isTyping) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        _firestore.collection('users').doc(currentUser.uid).update({
          'typingTo': '',
        });
      });
    }
  }


  Future<void> markMessagesAsRead(String chatId, String currentUserId) async {

/*    final unreadMessages2 = await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('receiverId')
        .where('isRead', isEqualTo: false)
        .get();
    print("unreadMessages2=> ${unreadMessages2.docs.last.data()}");*/

    final unreadMessages = await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: widget.currentUserID)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = FirebaseFirestore.instance.batch();

    for (var doc in unreadMessages.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    ctrl.selectedUserMessageIds.clear();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    final chatRoomId = getChatRoomId(currentUser!.uid, widget.receiverUserId);
    return WillPopScope(onWillPop: () async {
      Navigator.pop(context, true); // return a flag
      return false; // prevent default pop
    },
      child: Scaffold(
        appBar: AppBar(backgroundColor: Colors.white,
          actions: [
            // if (ctrl.selectedUserMessageIds.isNotEmpty)
              Obx(()=> Visibility(visible: ctrl.selectedUserMessageIds.isNotEmpty,
                child: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: deleteSelectedMessages,
                ),
              )),
          ],
          title:  Obx(()=> Text(ctrl.selectedUserMessageIds.isEmpty ? "Chat with ${widget.username}" : "${ctrl.selectedUserMessageIds.length} selected")) // Simple display
        ),
        body: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('chats')
                    .doc(chatRoomId)
                    .collection('messages')
                    .orderBy('timestamp')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Something went wrong'));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }
      
                  List<ChatMessage> messages = snapshot.data!.docs
                      .map((doc) => ChatMessage.fromSnapshot(doc))
                      .toList();
      
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    scrollController.animateTo(
                      scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  });
      
                  return ListView.builder(
                    shrinkWrap: true,
                    reverse: false,
                    controller: scrollController,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      markMessagesAsRead(widget.chatID,messages[index].id);
                      return Obx(()=> ctrl.selectedUserMessageIds.isNotEmpty ?ChatBubble(
                        index: index,
                        message: messages,
                        timeMessage: messages[index].timestamp,
                        isMe: messages[index].senderId == currentUser.uid,
                      ) : ChatBubble(
                        index: index,
                        message: messages,
                        timeMessage: messages[index].timestamp,
                        isMe: messages[index].senderId == currentUser.uid,
                      ));
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: buildTypingIndicator(),
            ),
            _buildChatInput(),
          ],
        ),
      ),
    );
  }

  Future<void> deleteSelectedMessages() async {
    final batch = _firestore.batch();

    for (var id in ctrl.selectedUserMessageIds) {
      final ref = _firestore
          .collection('chats')
          .doc(widget.chatID)
          .collection('messages')
          .doc(id);
      batch.delete(ref);
    }

    await batch.commit();
    ctrl.selectedUserMessageIds.clear();
  }


  Widget buildTypingIndicator() {
    final currentUser = _auth.currentUser;
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(widget.receiverUserId).snapshots(),
      builder: (context, snapshot) {

        if (snapshot.hasData &&
            snapshot.data!.data() != null &&
            (snapshot.data!.data() as Map)['typingTo'] == currentUser!.uid) {
          return  Text("${widget.username} is typing...", style: TextStyle(fontStyle: FontStyle.italic));
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildChatInput() {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: Row(
        children: [
          Expanded(
          child: Card(
            shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
            child: TextFormField(
            onChanged: (val){
            if(val.isNotEmpty){
              setTyping(true);
            }else{
              setTyping(false);
            }
          },
            controller: _messageController,
            decoration: InputDecoration(
              hintText: "Type Message ....",
              hintStyle: TextStyle(color: Colors.grey[400]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25.0),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25.0),
                borderSide: const BorderSide(color: Colors.blue, width: 2.0),
              ),
              filled: true,
              fillColor: Colors.grey[100],
              contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            ),
            style: const TextStyle(color: Colors.black),
                  ),
          ),
        ),
          SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(color: Colors.green,
                borderRadius: BorderRadius.circular(50)),
            child: IconButton(
              icon: Icon(Icons.send,color: Colors.white,size: 18,),
              onPressed: () async {
                _sendMessage(text: _messageController.text,);
                await ctrl.sendNotification(widget.userToken, widget.username, _messageController.text);
              },
            ),
          ),
        ],
      ),
    );
  }


  // Todo : pending ....
/*  Widget bubbleChat({required  List<ChatMessage> message ,required int index}){

    return Column(
      children: [
        Visibility(visible: showDate,
            child: Text(getChatDateLabel(widget.timeMessage) )),
        Align(
          alignment: message[index].senderId == currentUser.uid ? Alignment.topRight : Alignment.topLeft,
          child: GestureDetector(onLongPress: (){
            setState(() {
              if (isSelected) {
                selectedMessageIds.remove(widget.message[widget.index].id.toString());
              } else {
                selectedMessageIds.add(widget.message[widget.index].id.toString());
                print("id==> ${widget.message[widget.index].id}");
              }
            });
          },
            child: Container(
              padding: EdgeInsets.all(8.0),
              margin: EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
              decoration: BoxDecoration(
                color: widget.isMe ?  isSelected  == true ? Colors.green : Colors.blue[200] : Colors.grey[300],
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.message[widget.index].text.isNotEmpty)
                    Text(widget.message[widget.index].text,
                      style: TextStyle(color: Colors.black),
                    ),
                  SizedBox(height: 4),
                  Text(widget.message[widget.index].timestamp.toString().substring(11, 16),
                    style: TextStyle(color: Colors.grey[600], fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }*/
}


class ChatBubble extends StatefulWidget {

 List <ChatMessage> message=[];
  final bool isMe;
  final int index;
  late DateTime timeMessage;

  ChatBubble({ required this.isMe, required this.index,required this.timeMessage,required this.message});

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {

  final ChatController ctrl = Get.isRegistered<ChatController>()
      ? Get.find<ChatController>()
      : Get.put(ChatController());

   var showDate;

  @override
  Widget build(BuildContext context) {
    final current = widget.message[widget.index];
    final currentDate = formatDate(current.timestamp);

    String? previousDate;
    if (widget.index > 0) {
      final previous = widget.message[widget.index - 1];
      previousDate = formatDate(previous.timestamp);
    }
     showDate = previousDate != currentDate;

    final isSelected = ctrl.selectedUserMessageIds.contains(widget.message[widget.index].id.toString());
    return Column(
      children: [
        Visibility(visible: showDate,
            child: Text(getChatDateLabel(widget.timeMessage) )),
        Align(
          alignment: widget.isMe ? Alignment.topRight : Alignment.topLeft,
          child: GestureDetector(onLongPress: (){
            if(widget.isMe){
              ctrl.selectedUserMessageIds.add(widget.message[widget.index].id.toString());
              ctrl.selectedUserMessageIds.refresh();
            }
          },onTap: (){
            if(widget.isMe){
              if (ctrl.selectedUserMessageIds.isNotEmpty) {
                if (isSelected) {
                  ctrl.selectedUserMessageIds.remove(widget.message[widget.index].id.toString());
                  ctrl.selectedUserMessageIds.refresh();
                } else {
                  ctrl.selectedUserMessageIds.add(widget.message[widget.index].id.toString());
                  ctrl.selectedUserMessageIds.refresh();
                }
              }
            }
          },
            child: Container(
              padding: EdgeInsets.all(8.0),
              margin: EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
              decoration: BoxDecoration(
                color: widget.isMe ?  isSelected  == true ? Colors.green.withOpacity(0.3) : Colors.blue.withOpacity(0.3) : Colors.grey[300],
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.message[widget.index].text.isNotEmpty)
                    Text(widget.message[widget.index].text,
                      style: TextStyle(color: Colors.black),
                    ),
                  SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.message[widget.index].timestamp.toString().substring(11, 16),
                        style: TextStyle(color: Colors.grey[600], fontSize: 10),),
                      Visibility(visible: widget.isMe,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(
                            widget.message[widget.index].isRead ? Icons.done_all : Icons.done, // ✅ double tick if read
                            size: 16,
                            color: widget.message[widget.index].isRead ? Colors.blue : Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
  


  String getChatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(date.year, date.month, date.day);
    final diff = today.difference(messageDate).inDays;

    if (diff == 0) {
      return "Today";
    } else if (diff == 1) {
      return "Yesterday";
    } else if (diff < 7) {
      return DateFormat.EEEE().format(date); // e.g., "Monday"
    } else {
      return DateFormat('dd MMM yyyy').format(date); // e.g., "12 Apr 2025"
    }
  }


  String formatDate(DateTime date) {
    return "${date.year}-${date.month}-${date.day}"; // You can format this better using intl package
  }
}