import 'package:flutter/material.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/foundation.dart' as foundation;
import '../../core/constants/color_constants.dart';

/// A panel shown above the keyboard with:
///  • Tab 1 — full emoji picker
///  • Tab 2 — quick-access sticker row (emoji-based stickers)
///
/// WHY emoji_picker_flutter?
/// → It renders a native-feeling grid with category tabs, search,
///   and skin-tone support. We just configure colors to match our theme.
class EmojiPickerPanel extends StatefulWidget {
  final ValueChanged<String> onEmojiSelected;
  final ValueChanged<String> onStickerSelected;

  const EmojiPickerPanel({
    super.key,
    required this.onEmojiSelected,
    required this.onStickerSelected,
  });

  @override
  State<EmojiPickerPanel> createState() => _EmojiPickerPanelState();
}

class _EmojiPickerPanelState extends State<EmojiPickerPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl =
      TabController(length: 2, vsync: this);

  // ── Built-in sticker set (emoji strings) ────────────────────
  static const _stickers = [
    '😂', '🥰', '😍', '🤩', '😎', '🥳', '🤔', '😢',
    '😡', '🙏', '👏', '🔥', '💯', '❤️', '💔', '✨',
    '🎉', '🎊', '👀', '💀', '🫡', '😤', '🤯', '🥺',
  ];

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      color: AppColors.surfaceDark,
      child: Column(
        children: [
          // ─── Tabs ──────────────────────────────────────────
          TabBar(
            controller: _tabCtrl,
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textHint,
            tabs: const [
              Tab(icon: Icon(Icons.emoji_emotions_outlined, size: 20)),
              Tab(icon: Icon(Icons.auto_awesome_outlined, size: 20)),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // ─── Emoji picker ─────────────────────────
                EmojiPicker(
                  onEmojiSelected: (_, emoji) =>
                      widget.onEmojiSelected(emoji.emoji),
                  config: Config(
                    height: 256,
                    checkPlatformCompatibility: true,
                    emojiViewConfig: EmojiViewConfig(
                      emojiSizeMax: 28 *
                          (foundation.defaultTargetPlatform ==
                                  TargetPlatform.iOS
                              ? 1.2
                              : 1.0),
                      backgroundColor: AppColors.surfaceDark,
                    ),
                    skinToneConfig: const SkinToneConfig(),
                    categoryViewConfig: const CategoryViewConfig(
                      backgroundColor: AppColors.surfaceDark,
                      iconColor: AppColors.textHint,
                      iconColorSelected: AppColors.primary,
                      indicatorColor: AppColors.primary,
                    ),
                    bottomActionBarConfig: const BottomActionBarConfig(
                      backgroundColor: AppColors.surfaceDark,
                      buttonColor: AppColors.surfaceDark,
                      buttonIconColor: AppColors.textHint,
                    ),
                    searchViewConfig: const SearchViewConfig(
                      backgroundColor: AppColors.inputDark,
                      buttonIconColor: AppColors.textHint,
                    ),
                  ),
                ),

                // ─── Sticker grid ─────────────────────────
                GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: _stickers.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => widget.onStickerSelected(_stickers[i]),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.inputDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _stickers[i],
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
