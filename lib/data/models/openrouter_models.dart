/// Data models for OpenRouter API integration
/// 
/// This file contains request and response models for the OpenRouter chat completions API.
/// These models handle serialization/deserialization of API data.
library;

import 'dart:convert';

/// Represents a chat message in the OpenRouter API format
class ChatMessage {
  final String role;
  final String content;

  const ChatMessage({
    required this.role,
    required this.content,
  });

  Map<String, dynamic> toJson() {
    return {
      'role': role,
      'content': content,
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] as String,
      content: json['content'] as String,
    );
  }

  /// Creates a system message
  factory ChatMessage.system(String content) {
    return ChatMessage(role: 'system', content: content);
  }

  /// Creates a user message
  factory ChatMessage.user(String content) {
    return ChatMessage(role: 'user', content: content);
  }

  /// Creates an assistant message
  factory ChatMessage.assistant(String content) {
    return ChatMessage(role: 'assistant', content: content);
  }
}

/// Represents a request to the OpenRouter chat completions API
class OpenRouterRequest {
  final String model;
  final List<ChatMessage> messages;
  final double temperature;
  final int maxTokens;

  const OpenRouterRequest({
    required this.model,
    required this.messages,
    this.temperature = 0.7,
    this.maxTokens = 1000,
  });

  Map<String, dynamic> toJson() {
    return {
      'model': model,
      'messages': messages.map((m) => m.toJson()).toList(),
      'temperature': temperature,
      'max_tokens': maxTokens,
    };
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }
}

/// Represents usage information from the OpenRouter API response
class OpenRouterUsage {
  final int promptTokens;
  final int completionTokens;
  final int totalTokens;

  const OpenRouterUsage({
    required this.promptTokens,
    required this.completionTokens,
    required this.totalTokens,
  });

  factory OpenRouterUsage.fromJson(Map<String, dynamic> json) {
    return OpenRouterUsage(
      promptTokens: json['prompt_tokens'] as int? ?? 0,
      completionTokens: json['completion_tokens'] as int? ?? 0,
      totalTokens: json['total_tokens'] as int? ?? 0,
    );
  }
}

/// Represents a choice in the OpenRouter API response
class OpenRouterChoice {
  final int index;
  final ChatMessage message;
  final String finishReason;

  const OpenRouterChoice({
    required this.index,
    required this.message,
    required this.finishReason,
  });

  factory OpenRouterChoice.fromJson(Map<String, dynamic> json) {
    return OpenRouterChoice(
      index: json['index'] as int? ?? 0,
      message: ChatMessage.fromJson(json['message'] as Map<String, dynamic>),
      finishReason: json['finish_reason'] as String? ?? '',
    );
  }
}

/// Represents a response from the OpenRouter chat completions API
class OpenRouterResponse {
  final String id;
  final String object;
  final int created;
  final String model;
  final List<OpenRouterChoice> choices;
  final OpenRouterUsage usage;

  const OpenRouterResponse({
    required this.id,
    required this.object,
    required this.created,
    required this.model,
    required this.choices,
    required this.usage,
  });

  factory OpenRouterResponse.fromJson(Map<String, dynamic> json) {
    return OpenRouterResponse(
      id: json['id'] as String? ?? '',
      object: json['object'] as String? ?? '',
      created: json['created'] as int? ?? 0,
      model: json['model'] as String? ?? '',
      choices: (json['choices'] as List<dynamic>?)
          ?.map((choice) => OpenRouterChoice.fromJson(choice as Map<String, dynamic>))
          .toList() ?? [],
      usage: OpenRouterUsage.fromJson(json['usage'] as Map<String, dynamic>? ?? {}),
    );
  }

  factory OpenRouterResponse.fromJsonString(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return OpenRouterResponse.fromJson(json);
  }

  /// Gets the content of the first choice, or empty string if no choices
  String get content {
    if (choices.isEmpty) return '';
    return choices.first.message.content;
  }

  /// Returns true if the response has valid content
  bool get hasContent {
    return choices.isNotEmpty && choices.first.message.content.isNotEmpty;
  }
}

/// Represents an error response from the OpenRouter API
class OpenRouterError {
  final String message;
  final String type;
  final String? code;

  const OpenRouterError({
    required this.message,
    required this.type,
    this.code,
  });

  factory OpenRouterError.fromJson(Map<String, dynamic> json) {
    return OpenRouterError(
      message: json['message'] as String? ?? 'Unknown error',
      type: json['type'] as String? ?? 'unknown',
      code: json['code'] as String?,
    );
  }

  factory OpenRouterError.fromJsonString(String jsonString) {
    try {
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      final error = json['error'] as Map<String, dynamic>? ?? json;
      return OpenRouterError.fromJson(error);
    } catch (e) {
      return OpenRouterError(
        message: 'Failed to parse error response: $e',
        type: 'parse_error',
      );
    }
  }

  @override
  String toString() {
    return 'OpenRouterError(type: $type, message: $message, code: $code)';
  }
}