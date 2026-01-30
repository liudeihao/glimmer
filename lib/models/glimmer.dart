/// 灵感的载体类型
enum GlimmerType { text, image, link, audio }

/// 一条灵感
///
/// 字段极简：
/// - id: 唯一标识
/// - content: 灵感本体
/// - createdAt: 那一刻
/// - type: 载体类型
/// - mediaPath: 媒体路径（可选）
/// - realized: 是否已「实现」（毕业，离开浮现池）
class Glimmer {
  final String id;
  final String content;
  final DateTime createdAt;
  final GlimmerType type;
  final String? mediaPath;
  final bool realized;

  const Glimmer({
    required this.id,
    required this.content,
    required this.createdAt,
    this.type = GlimmerType.text,
    this.mediaPath,
    this.realized = false,
  });

  /// 从 JSON 恢复
  factory Glimmer.fromJson(Map<String, dynamic> json) {
    return Glimmer(
      id: json['id'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      type: GlimmerType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => GlimmerType.text,
      ),
      mediaPath: json['mediaPath'] as String?,
      realized: json['realized'] as bool? ?? false,
    );
  }

  /// 转为 JSON 存储
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'type': type.name,
      'mediaPath': mediaPath,
      'realized': realized,
    };
  }

  /// 创建已实现的副本
  Glimmer copyWithRealized() {
    return Glimmer(
      id: id,
      content: content,
      createdAt: createdAt,
      type: type,
      mediaPath: mediaPath,
      realized: true,
    );
  }
}
