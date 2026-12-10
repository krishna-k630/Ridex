import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../services/storage/local_storage_service.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/chat_repository.dart';

/// Local-only chat. Messages are never delivered to the Captain App.
class MockChatRepository implements ChatRepository {
  MockChatRepository(this._storage, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final LocalStorageService _storage;
  final Uuid _uuid;

  @override
  List<String> get quickReplies => const [
        'I am at the entrance',
        'Please wait 2 minutes',
        'Where are you?',
        'Coming down now',
      ];

  @override
  Future<List<ChatMessage>> getMessages(String rideId) async {
    final String? raw =
        _storage.getString('${StorageKeys.rideChatPrefix}$rideId');
    if (raw == null || raw.isEmpty) {
      return [
        ChatMessage(
          id: 'sys_1',
          rideId: rideId,
          text:
              'Demo chat only — messages stay on this device and are not sent to a captain.',
          sender: ChatSender.system,
          createdAt: DateTime.now(),
        ),
      ];
    }
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ChatMessage> sendMessage({
    required String rideId,
    required String text,
  }) async {
    final List<ChatMessage> current = await getMessages(rideId);
    final ChatMessage pending = ChatMessage(
      id: _uuid.v4(),
      rideId: rideId,
      text: text.trim(),
      sender: ChatSender.customer,
      createdAt: DateTime.now(),
      status: ChatSendStatus.sending,
    );
    current.add(pending);
    await _persist(rideId, current);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final ChatMessage sent = pending.copyWith(status: ChatSendStatus.sent);
    final List<ChatMessage> next = [...current]
      ..removeWhere((e) => e.id == pending.id)
      ..add(sent);

    // Simulated captain auto-reply (demo).
    next.add(
      ChatMessage(
        id: _uuid.v4(),
        rideId: rideId,
        text: 'Demo captain: Got it, on my way!',
        sender: ChatSender.captain,
        createdAt: DateTime.now().add(const Duration(seconds: 1)),
      ),
    );
    await _persist(rideId, next);
    return sent;
  }

  @override
  Future<ChatMessage> retryMessage(ChatMessage message) {
    return sendMessage(rideId: message.rideId, text: message.text);
  }

  Future<void> _persist(String rideId, List<ChatMessage> messages) {
    return _storage.setString(
      '${StorageKeys.rideChatPrefix}$rideId',
      jsonEncode(messages.map((e) => e.toJson()).toList()),
    );
  }
}
