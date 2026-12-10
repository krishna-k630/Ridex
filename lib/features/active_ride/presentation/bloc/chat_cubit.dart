import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/chat_repository.dart';

class ChatState extends Equatable {
  const ChatState({
    this.messages = const [],
    this.sending = false,
    this.message,
  });

  final List<ChatMessage> messages;
  final bool sending;
  final String? message;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? sending,
    String? message,
    bool clearMessage = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      sending: sending ?? this.sending,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [messages, sending, message];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this._repository, {required this.rideId})
      : super(const ChatState());

  final ChatRepository _repository;
  final String rideId;

  List<String> get quickReplies => _repository.quickReplies;

  Future<void> load() async {
    final List<ChatMessage> messages = await _repository.getMessages(rideId);
    emit(state.copyWith(messages: messages));
  }

  Future<void> send(String text) async {
    if (text.trim().isEmpty) return;
    emit(state.copyWith(sending: true, clearMessage: true));
    try {
      await _repository.sendMessage(rideId: rideId, text: text);
      final List<ChatMessage> messages = await _repository.getMessages(rideId);
      emit(state.copyWith(messages: messages, sending: false));
    } catch (_) {
      emit(
        state.copyWith(
          sending: false,
          message: 'Demo chat failed to save locally. Retry.',
        ),
      );
    }
  }

  Future<void> retry(ChatMessage failed) async {
    await _repository.retryMessage(failed);
    final List<ChatMessage> messages = await _repository.getMessages(rideId);
    emit(state.copyWith(messages: messages));
  }
}
