import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/glimmer.dart';

/// 灵感存储服务
///
/// 极简设计：
/// - 本地 JSON 文件存储
/// - 无云同步
/// - 无复杂索引
class GlimmerStore {
  static const _fileName = 'glimmers.json';
  static const _mediaDir = 'glimmer_media';
  static final _uuid = Uuid();

  List<Glimmer> _glimmers = [];
  bool _loaded = false;

  /// 获取存储文件路径
  Future<File> get _file async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  /// 获取媒体存储目录
  Future<Directory> get _mediaDirPath async {
    final dir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory('${dir.path}/$_mediaDir');
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    return mediaDir;
  }

  /// 加载所有灵感
  Future<void> load() async {
    if (_loaded) return;

    try {
      final file = await _file;
      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> jsonList = json.decode(content);
        _glimmers = jsonList.map((j) => Glimmer.fromJson(j)).toList();
      }
    } catch (e) {
      // 静默失败，允许模糊
      _glimmers = [];
    }

    _loaded = true;
  }

  /// 保存所有灵感
  Future<void> _save() async {
    final file = await _file;
    final content = json.encode(_glimmers.map((g) => g.toJson()).toList());
    await file.writeAsString(content);
  }

  /// 捕获一条灵感
  ///
  /// 不需要确认，不需要提示
  Future<Glimmer> capture(
    String content, {
    GlimmerType type = GlimmerType.text,
    String? mediaPath,
  }) async {
    await load();

    final glimmer = Glimmer(
      id: _uuid.v4(),
      content: content.trim(),
      createdAt: DateTime.now(),
      type: type,
      mediaPath: mediaPath,
    );

    _glimmers.insert(0, glimmer);
    await _save();

    return glimmer;
  }

  /// 捕获图片灵感
  ///
  /// 拍完即存，不进入编辑
  Future<Glimmer> captureImage(File imageFile) async {
    await load();

    final mediaDir = await _mediaDirPath;
    final id = _uuid.v4();
    final ext = imageFile.path.split('.').last;
    final savedPath = '${mediaDir.path}/$id.$ext';

    // 复制图片到应用目录
    await imageFile.copy(savedPath);

    final glimmer = Glimmer(
      id: id,
      content: '', // 图片不需要文字描述
      createdAt: DateTime.now(),
      type: GlimmerType.image,
      mediaPath: savedPath,
    );

    _glimmers.insert(0, glimmer);
    await _save();

    return glimmer;
  }

  /// 让灵感浮现
  ///
  /// 随机返回几条旧灵感，触发联想
  /// 已「实现」的灵感不会浮现
  Future<List<Glimmer>> emerge({int count = 3}) async {
    await load();

    // 只从未实现的灵感中浮现
    final unrealized = _glimmers.where((g) => !g.realized).toList();
    if (unrealized.isEmpty) return [];

    final random = Random();
    final available = List<Glimmer>.from(unrealized);
    final result = <Glimmer>[];

    final actualCount = min(count, available.length);

    for (var i = 0; i < actualCount; i++) {
      final index = random.nextInt(available.length);
      result.add(available.removeAt(index));
    }

    return result;
  }

  /// 放手 - 让灵感消散
  Future<void> release(String id) async {
    await load();
    _glimmers.removeWhere((g) => g.id == id);
    await _save();
  }

  /// 实现 - 让灵感毕业
  ///
  /// 这是一个出口，不是强化
  /// 实现后的灵感不再随机浮现，但仍可在「全部微光」中看到
  Future<void> realize(String id) async {
    await load();
    final index = _glimmers.indexWhere((g) => g.id == id);
    if (index != -1) {
      _glimmers[index] = _glimmers[index].copyWithRealized();
      await _save();
    }
  }

  /// 获取已实现的灵感
  Future<List<Glimmer>> getRealizedGlimmers() async {
    await load();
    return _glimmers.where((g) => g.realized).toList();
  }

  /// 获取全部灵感（只读视角）
  ///
  /// 按时间倒序，用于回看，不用于管理
  Future<List<Glimmer>> getAll() async {
    await load();
    return List.unmodifiable(_glimmers);
  }

  /// 导出为纯文本
  ///
  /// 出口，不是增强
  Future<String> exportAsText() async {
    await load();

    if (_glimmers.isEmpty) return '（空空如也）';

    final buffer = StringBuffer();
    buffer.writeln('# 微光');
    buffer.writeln('');

    for (final g in _glimmers) {
      final date =
          '${g.createdAt.year}.${g.createdAt.month}.${g.createdAt.day}';
      buffer.writeln('---');
      buffer.writeln(g.content);
      buffer.writeln('— $date');
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// 清空全部
  ///
  /// 极端退路，允许重新开始
  Future<void> clearAll() async {
    _glimmers = [];
    _loaded = true;
    await _save();
  }

  /// 灵感总数（仅用于判断是否有灵感）
  Future<int> get count async {
    await load();
    return _glimmers.length;
  }
}
