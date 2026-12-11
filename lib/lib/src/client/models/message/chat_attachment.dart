class ChatAttachment {
  const ChatAttachment({
    required this.url,
    this.mimeType,
    this.fileName,
    this.byteSize,
    this.kind,
  });

  final String url;
  final String? mimeType;
  final String? fileName;
  final int? byteSize;
  final String? kind;

  factory ChatAttachment.fromJson(Map<String, dynamic> json) {
    final rawByteSize = json['byteSize'] ?? json['size'];
    return ChatAttachment(
      url: json['url']?.toString() ?? json['fileUrl']?.toString() ?? '',
      mimeType: json['mimeType']?.toString() ?? json['fileType']?.toString(),
      fileName: json['fileName']?.toString(),
      byteSize: rawByteSize is num
          ? rawByteSize.toInt()
          : int.tryParse(rawByteSize?.toString() ?? ''),
      kind: json['kind']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      if (mimeType != null) 'mimeType': mimeType,
      if (fileName != null) 'fileName': fileName,
      if (byteSize != null) 'byteSize': byteSize,
      if (kind != null) 'kind': kind,
    };
  }
}