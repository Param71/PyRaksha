import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Universal Web & Mobile Image Picker Helper
class ImagePickerHelper {
  static Future<String?> pickImageBase64() async {
    return null;
  }
}

// Widget to render either a custom Base64/Network photo or an Emoji Avatar with zero flicker
class UserAvatarView extends StatelessWidget {
  final String? avatarUrl;
  final int avatarIndex;
  final double size;
  final Color? borderColor;

  const UserAvatarView({
    super.key,
    this.avatarUrl,
    this.avatarIndex = 0,
    this.size = 64,
    this.borderColor,
  });

  // In-memory cache for decoded MemoryImage providers and bytes to eliminate flicker completely
  static final Map<String, MemoryImage> _memoryImageCache = {};
  static final Map<String, Uint8List> _bytesCache = {};

  static const List<Map<String, dynamic>> defaultAvatars = [
    {'emoji': '🌸', 'color': Color(0xFFFF758C), 'label': 'Cherry Blossom'},
    {'emoji': '🎀', 'color': Color(0xFFFF6F91), 'label': 'Ribbon'},
    {'emoji': '💖', 'color': Color(0xFFE91E63), 'label': 'Heart'},
    {'emoji': '🦋', 'color': Color(0xFF00B4D8), 'label': 'Butterfly'},
    {'emoji': '✨', 'color': Color(0xFF845EC2), 'label': 'Magic Glow'},
    {'emoji': '👑', 'color': Color(0xFFFF9671), 'label': 'Princess'},
  ];

  static const List<String> presetPhotoUrls = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=150&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150&auto=format&fit=crop&q=80',
  ];

  @override
  Widget build(BuildContext context) {
    final idx = avatarIndex.clamp(0, defaultAvatars.length - 1);
    final avatarItem = defaultAvatars[idx];
    final bool hasCustomPhoto = avatarUrl != null && avatarUrl!.trim().isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor ?? Colors.white,
          width: size > 50 ? 2.5 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33E94B76),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: hasCustomPhoto
            ? (avatarUrl!.startsWith('data:image')
                ? _buildCachedBase64Image(avatarUrl!, avatarItem)
                : Image.network(
                    avatarUrl!,
                    key: ValueKey(avatarUrl),
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (ctx, err, stack) => _buildEmojiFallback(avatarItem),
                  ))
            : _buildEmojiFallback(avatarItem),
      ),
    );
  }

  Widget _buildCachedBase64Image(String dataUrl, Map<String, dynamic> fallbackItem) {
    try {
      if (!_memoryImageCache.containsKey(dataUrl)) {
        final base64Str = dataUrl.split(',').last;
        final Uint8List bytes = base64Decode(base64Str);
        _bytesCache[dataUrl] = bytes;
        _memoryImageCache[dataUrl] = MemoryImage(bytes);
      }

      return Image(
        key: ValueKey(dataUrl.hashCode),
        image: _memoryImageCache[dataUrl]!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (ctx, err, stack) => _buildEmojiFallback(fallbackItem),
      );
    } catch (e) {
      return _buildEmojiFallback(fallbackItem);
    }
  }

  Widget _buildEmojiFallback(Map<String, dynamic> item) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: (item['color'] as Color).withValues(alpha: 0.25),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (item['color'] as Color).withValues(alpha: 0.35),
            (item['color'] as Color).withValues(alpha: 0.85),
          ],
        ),
      ),
      child: Center(
        child: Text(
          item['emoji'] as String,
          style: TextStyle(fontSize: size * 0.46),
        ),
      ),
    );
  }
}
