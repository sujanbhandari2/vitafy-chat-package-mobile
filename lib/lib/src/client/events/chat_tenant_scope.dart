class ChatTenantScope {
  const ChatTenantScope({
    required this.tenantId,
  });

  final String tenantId;

  factory ChatTenantScope.fromJson(Map<String, dynamic> json) {
    return ChatTenantScope(
      tenantId: json['tenantId']?.toString() ?? '',
    );
  }
}