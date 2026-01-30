import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/glimmer.dart';
import '../services/glimmer_store.dart';
import '../services/settings.dart';
import 'all_glimmers.dart';
import 'realized_glimmers.dart';
import 'settings.dart';

/// 微光主页
///
/// 设计原则：
/// - 打开即输入
/// - 输入完成即保存
/// - 旧灵感随机浮现
class GlimmerHome extends StatefulWidget {
  const GlimmerHome({super.key});

  @override
  State<GlimmerHome> createState() => _GlimmerHomeState();
}

class _GlimmerHomeState extends State<GlimmerHome>
    with TickerProviderStateMixin {
  final _store = GlimmerStore();
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _imagePicker = ImagePicker();

  List<Glimmer> _emerged = [];
  bool _isCapturing = false;
  GlimmerSettings _settings = const GlimmerSettings();

  @override
  void initState() {
    super.initState();
    _loadSettings();

    // 打开即聚焦
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  Future<void> _loadSettings() async {
    final settings = await GlimmerSettings.load();
    setState(() => _settings = settings);
    _loadEmerged();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// 加载浮现的灵感
  Future<void> _loadEmerged() async {
    final emerged = await _store.emerge(count: _settings.emergeCount);
    setState(() {
      _emerged = emerged;
    });
  }

  /// 捕获灵感
  Future<void> _capture() async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    setState(() => _isCapturing = true);

    await _store.capture(content);

    _controller.clear();

    // 简短的保存反馈
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已捕获'),
          duration: Duration(milliseconds: 800),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    // 短暂的视觉反馈后，刷新浮现
    await Future.delayed(const Duration(milliseconds: 300));

    await _loadEmerged();

    setState(() => _isCapturing = false);

    // 保持焦点
    _focusNode.requestFocus();
  }

  /// 捕获图片 - 拍完即存
  Future<void> _captureImage() async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image == null) return;

    setState(() => _isCapturing = true);

    await _store.captureImage(File(image.path));

    await Future.delayed(const Duration(milliseconds: 300));
    await _loadEmerged();

    setState(() => _isCapturing = false);
  }

  /// 放手 - 让灵感消散
  Future<void> _release(Glimmer glimmer) async {
    await _store.release(glimmer.id);
    setState(() {
      _emerged.removeWhere((g) => g.id == glimmer.id);
    });
  }

  /// 确认放手
  void _confirmRelease(Glimmer glimmer) {
    // 对话框内需要使用当前的 _settings，所以每次显示时都重新构建
    final currentSettings = _settings;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: currentSettings.theme.cardBackground,
          title: Text(
            '放手这个灵感？',
            style: TextStyle(color: currentSettings.theme.textColor),
          ),
          content: Text(
            '这个想法会消散，无法恢复。',
            style: TextStyle(color: currentSettings.theme.secondaryTextColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                '继续思考',
                style: TextStyle(color: currentSettings.theme.secondaryTextColor),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _release(glimmer);
              },
              child: Text(
                '放手',
                style: TextStyle(color: currentSettings.theme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 实现 - 让灵感毕业
  Future<void> _realize(Glimmer glimmer) async {
    await _store.realize(glimmer.id);
    setState(() {
      _emerged.removeWhere((g) => g.id == glimmer.id);
    });
  }

  /// 确认实现
  void _confirmRealize(Glimmer glimmer) {
    // 对话框内需要使用当前的 _settings，所以每次显示时都重新构建
    final currentSettings = _settings;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: currentSettings.theme.cardBackground,
          title: Text(
            '实现这个灵感？',
            style: TextStyle(color: currentSettings.theme.textColor),
          ),
          content: Text(
            '这个想法会被记录为已实现。',
            style: TextStyle(color: currentSettings.theme.secondaryTextColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                '再等等',
                style: TextStyle(color: currentSettings.theme.secondaryTextColor),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _realize(glimmer);
              },
              child: Text(
                '实现',
                style: TextStyle(color: currentSettings.theme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 显示退路菜单
  void _showEscapeMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _settings.theme.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 把手
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: _settings.theme.secondaryTextColor.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // 全部微光
            _buildMenuItem(
              icon: Icons.blur_on,
              label: '全部微光',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AllGlimmersPage()),
                ).then((_) => _loadEmerged());
              },
            ),
            const SizedBox(height: 8),
            // 已实现
            _buildMenuItem(
              icon: Icons.check_circle_outline,
              label: '已实现',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RealizedGlimmersPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            // 导出
            _buildMenuItem(
              icon: Icons.output,
              label: '导出为文本',
              onTap: () async {
                Navigator.pop(context);
                final text = await _store.exportAsText();
                await Clipboard.setData(ClipboardData(text: text));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('已复制到剪贴板'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 8),
            // 清空
            _buildMenuItem(
              icon: Icons.delete_outline,
              label: '清空全部',
              color: const Color(0xFFFF6B6B),
              onTap: () => _confirmClearAll(),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            // 设置
            _buildMenuItem(
              icon: Icons.settings_outlined,
              label: '设置',
              onTap: () {
                Navigator.pop(context);
                Navigator.push<GlimmerSettings>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SettingsPage(
                      onSettingsChanged: (newSettings) {
                        // 实时更新设置
                        setState(() => _settings = newSettings);
                        _loadEmerged();
                      },
                    ),
                  ),
                ).then((newSettings) {
                  if (newSettings != null) {
                    setState(() => _settings = newSettings);
                    _loadEmerged();
                  }
                });
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? _settings.theme.secondaryTextColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: c, size: 22),
            const SizedBox(width: 16),
            Text(label, style: TextStyle(fontSize: 16, color: c)),
          ],
        ),
      ),
    );
  }

  /// 确认清空
  void _confirmClearAll() {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _settings.theme.cardBackground,
        title: Text(
          '清空全部微光？',
          style: TextStyle(color: _settings.theme.textColor),
        ),
        content: Text(
          '这个操作无法撤销。\n所有灵感都会消散。',
          style: TextStyle(color: _settings.theme.secondaryTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('再想想'),
          ),
          TextButton(
            onPressed: () async {
              await _store.clearAll();
              if (mounted) {
                Navigator.pop(context);
                _loadEmerged();
              }
            },
            child: Text('清空', style: TextStyle(color: _settings.theme.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 沉浸式状态栏
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: _settings.theme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // 菜单入口 - 极简，不打扰
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _showEscapeMenu,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.more_horiz,
                      color: _settings.theme.secondaryTextColor,
                      size: 24,
                    ),
                  ),
                ),
              ),

              // 输入区 - 核心
              _buildCaptureArea(),

              const SizedBox(height: 32),

              // 浮现区 - 旧灵感
              Expanded(child: _buildEmergedArea()),
            ],
          ),
        ),
      ),
    );
  }

  /// 捕获区
  Widget _buildCaptureArea() {
    return AnimatedOpacity(
      opacity: _isCapturing ? 0.5 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _settings.theme.cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                maxLines: null,
                minLines: 3,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
                style: TextStyle(
                  fontSize: 18,
                  height: 1.6,
                  color: _settings.theme.textColor,
                ),
                decoration: InputDecoration(
                  hintText: '此刻想到了什么...',
                  hintStyle: TextStyle(
                    color: _settings.theme.secondaryTextColor,
                    fontSize: 18,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            // 底部工具栏
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 图片按钮
                GestureDetector(
                  onTap: _captureImage,
                  child: Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Icon(
                      Icons.image_outlined,
                      color: _settings.theme.secondaryTextColor.withValues(
                        alpha: 0.6,
                      ),
                      size: 22,
                    ),
                  ),
                ),
                // 提交按钮
                GestureDetector(
                  onTap: _capture,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _settings.theme.primary.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '捕获',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 浮现区
  Widget _buildEmergedArea() {
    if (_emerged.isEmpty) {
      // 空状态也支持下拉刷新
      return RefreshIndicator(
        onRefresh: _loadEmerged,
        color: _settings.theme.primary,
        backgroundColor: _settings.theme.cardBackground,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            Center(
              child: Text(
                '灵感会在这里浮现\n\n下拉刷新，遇见旧想法',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _settings.theme.secondaryTextColor,
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadEmerged,
      color: _settings.theme.primary,
      backgroundColor: _settings.theme.cardBackground,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _emerged.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final glimmer = _emerged[index];
          return _buildGlimmerCard(glimmer);
        },
      ),
    );
  }

  /// 单条灵感卡片
  Widget _buildGlimmerCard(Glimmer glimmer) {
    return Dismissible(
      key: Key(glimmer.id),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          // 左滑 - 放手
          _confirmRelease(glimmer);
          return false;
        } else {
          // 右滑 - 实现
          _confirmRealize(glimmer);
          return false;
        }
      },
      background: Container(
        // 右滑背景 - 实现
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        decoration: BoxDecoration(
          color: _settings.theme.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '实现',
          style: TextStyle(
            color: _settings.theme.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      secondaryBackground: Container(
        // 左滑背景 - 放手
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: Color(0xFFFF6B6B).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          '放手',
          style: TextStyle(
            color: Color(0xFFFF6B6B),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _settings.theme.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _settings.theme.secondaryTextColor.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 根据类型显示不同内容
            _buildGlimmerContent(glimmer),
            const SizedBox(height: 8),
            Text(
              _formatTime(glimmer.createdAt),
              style: TextStyle(
                fontSize: 12,
                color: _settings.theme.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 根据类型构建灵感内容
  Widget _buildGlimmerContent(Glimmer glimmer) {
    switch (glimmer.type) {
      case GlimmerType.image:
        if (glimmer.mediaPath != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(glimmer.mediaPath!),
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          );
        }
        return Text(
          '（图片已丢失）',
          style: TextStyle(color: _settings.theme.secondaryTextColor),
        );

      case GlimmerType.text:
      case GlimmerType.link:
      case GlimmerType.audio:
      default:
        return Text(
          glimmer.content,
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: _settings.theme.textColor,
          ),
        );
    }
  }

  /// 格式化时间 - 根据设置决定显示方式
  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    final thresholdHours = _settings.relativeTimeHours;

    // 在阈值范围内，显示相对时间
    if (diff.inHours < thresholdHours) {
      if (diff.inMinutes < 1) return '刚刚';
      if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
      return '${diff.inHours} 小时前';
    }

    // 超过阈值，显示具体日期时间
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    if (diff.inDays < 7) {
      return '${diff.inDays} 天前 $hour:$minute';
    }

    // 更久远的，显示完整日期
    return '${time.year}.${time.month}.${time.day} $hour:$minute';
  }
}
