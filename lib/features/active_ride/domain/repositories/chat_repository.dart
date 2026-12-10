import '../entities/chat_message.dart';

abstract class ChatRepository {
  Future<List<ChatMessage>> getMessages(String rideId);

  Future<ChatMessage> sendMessage({
    required String rideId,
    required String text,
  });

  Future<ChatMessage> retryMessage(ChatMessage message);

  List<String> get quickReplies;
}
