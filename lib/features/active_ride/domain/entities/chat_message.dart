import 'package:equatable/equatable.dart';

enum ChatSender { customer, captain, system }

enum ChatSendStatus { sending, sent, failed }

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.rideId,
    required this.text,
    required this.sender,
    required this.createdAt,
    this.status = ChatSendStatus.sent,
  });

  final String id;
  final String rideId;
  final String text;
  final ChatSender sender;
  final DateTime createdAt;
  final ChatSendStatus status;

  ChatMessage copyWith({ChatSendStatus? status}) {
    return ChatMessage(
      id: id,
      rideId: rideId,
      text: text,
      sender: sender,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'rideId': rideId,
        'text': text,
        'sender': sender.name,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      rideId: json['rideId'] as String,
      text: json['text'] as String,
      sender: ChatSender.values.firstWhere(
        (e) => e.name == json['sender'],
        orElse: () => ChatSender.system,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: ChatSendStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ChatSendStatus.sent,
      ),
    );
  }

  @override
  List<Object?> get props => [id, rideId, text, sender, createdAt, status];
}
