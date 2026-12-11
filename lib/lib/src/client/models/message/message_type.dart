enum MessageType {
  text,
  image,
  voice,
  video,
  file,
  link,
  other,
}

MessageType parseMessageType(String rawType) {
  switch (rawType.toUpperCase()) {
    case 'IMAGE':
      return MessageType.image;
    case 'VOICE':
      return MessageType.voice;
    case 'VIDEO':
      return MessageType.video;
    case 'FILE':
      return MessageType.file;
    case 'LINK':
      return MessageType.link;
    case 'OTHER':
      return MessageType.other;
    case 'TEXT':
    default:
      return MessageType.text;
  }
}

extension MessageTypeX on MessageType {
  String get apiValue {
    switch (this) {
      case MessageType.text:
        return 'TEXT';
      case MessageType.image:
        return 'IMAGE';
      case MessageType.voice:
        return 'VOICE';
      case MessageType.video:
        return 'VIDEO';
      case MessageType.file:
        return 'FILE';
      case MessageType.link:
        return 'LINK';
      case MessageType.other:
        return 'OTHER';
    }
  }
}