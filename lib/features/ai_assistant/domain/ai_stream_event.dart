sealed class AiStreamEvent {
  const AiStreamEvent();

  factory AiStreamEvent.fromFrame({
    required String event,
    required Map<String, dynamic> data,
  }) {
    return switch (event) {
      'chunk' => AiChunkEvent(text: data['text'] as String? ?? ''),
      'done' => AiDoneEvent(
        conversationId: data['conversationId'] as String? ?? '',
        userMessageId: data['userMessageId'] as String?,
        assistantMessageId: data['assistantMessageId'] as String?,
        model: data['model'] as String?,
        stopReason: data['stopReason'] as String?,
        tokensInput: data['tokensInput'] as int?,
        tokensOutput: data['tokensOutput'] as int?,
      ),
      'error' => AiErrorEvent(message: data['message'] as String? ?? ''),
      _ => AiUnknownEvent(event: event, data: data),
    };
  }
}

class AiChunkEvent extends AiStreamEvent {
  const AiChunkEvent({required this.text});

  final String text;
}

class AiDoneEvent extends AiStreamEvent {
  const AiDoneEvent({
    required this.conversationId,
    this.userMessageId,
    this.assistantMessageId,
    this.model,
    this.stopReason,
    this.tokensInput,
    this.tokensOutput,
  });

  final String conversationId;
  final String? userMessageId;
  final String? assistantMessageId;
  final String? model;
  final String? stopReason;
  final int? tokensInput;
  final int? tokensOutput;
}

class AiErrorEvent extends AiStreamEvent {
  const AiErrorEvent({required this.message});

  final String message;
}

class AiUnknownEvent extends AiStreamEvent {
  const AiUnknownEvent({required this.event, required this.data});

  final String event;
  final Map<String, dynamic> data;
}
