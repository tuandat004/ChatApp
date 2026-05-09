import 'package:flutter/material.dart';
import '../../core/constants/color_constants.dart';
import 'emoji_picker_panel.dart';

/// The bottom input bar of the chat screen.
///
/// WHY a separate widget?
/// → Keeps ChatScreen clean. All input-related state (emoji panel open/closed)
///   lives here so the parent does not need to know about it.
///
/// Responsibilities:
/// • Text field with send button
/// • Emoji / sticker picker toggle
/// • Image picker button
/// • Exposes callbacks upward — no business logic here
class ChatInput extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onTextChanged;
  final VoidCallback onSendText;
  final VoidCallback onPickImage;
  final ValueChanged<String> onSendSticker; // sticker = emoji string

  const ChatInput({
    super.key,
    required this.controller,
    required this.onTextChanged,
    required this.onSendText,
    required this.onPickImage,
    required this.onSendSticker,
  });

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput>
    with SingleTickerProviderStateMixin {
  bool _showEmojiPanel = false;
  final FocusNode _focusNode = FocusNode();

  late final AnimationController _animCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  late final Animation<double> _fadeAnim =
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);

  @override
  void dispose() {
    _focusNode.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  void _toggleEmojiPanel() {
    if (_showEmojiPanel) {
      _focusNode.requestFocus();
      _animCtrl.reverse().then((_) {
        if (mounted) setState(() => _showEmojiPanel = false);
      });
    } else {
      _focusNode.unfocus();
      setState(() => _showEmojiPanel = true);
      _animCtrl.forward();
    }
  }

  void _onEmojiSelected(String emoji) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final newText = text.replaceRange(
      sel.start < 0 ? text.length : sel.start,
      sel.end < 0 ? text.length : sel.end,
      emoji,
    );
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
          offset: (sel.start < 0 ? text.length : sel.start) + emoji.length),
    );
    widget.onTextChanged(newText);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ─── Input row ───────────────────────────────────────────
        Container(
          color: AppColors.surfaceDark,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Emoji toggle
                _InputIconButton(
                  icon: _showEmojiPanel
                      ? Icons.keyboard_rounded
                      : Icons.emoji_emotions_outlined,
                  onTap: _toggleEmojiPanel,
                ),

                // Text field
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: BoxDecoration(
                      color: AppColors.inputDark,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      onChanged: (val) {
                        widget.onTextChanged(val);
                        setState(() {});
                      },
                      onTap: () {
                        if (_showEmojiPanel) {
                          _animCtrl.reverse().then((_) {
                            if (mounted) {
                              setState(() => _showEmojiPanel = false);
                            }
                          });
                        }
                      },
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: 'Type a message…',
                        hintStyle:
                            TextStyle(color: AppColors.textHint, fontSize: 14),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),

                // Image button (only when text is empty)
                if (widget.controller.text.trim().isEmpty)
                  _InputIconButton(
                    icon: Icons.image_outlined,
                    onTap: widget.onPickImage,
                  ),

                const SizedBox(width: 4),

                // Send button
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: widget.controller.text.trim().isNotEmpty
                      ? _SendButton(key: const ValueKey('send'), onTap: widget.onSendText)
                      : const SizedBox.shrink(key: ValueKey('empty')),
                ),
              ],
            ),
          ),
        ),

        // ─── Emoji / sticker panel ───────────────────────────────
        if (_showEmojiPanel)
          FadeTransition(
            opacity: _fadeAnim,
            child: EmojiPickerPanel(
              onEmojiSelected: _onEmojiSelected,
              onStickerSelected: widget.onSendSticker,
            ),
          ),
      ],
    );
  }
}

// ─── Small helpers ─────────────────────────────────────────────────────────────

class _InputIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _InputIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.textSecondary, size: 24),
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(),
    );
  }
}

class _SendButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SendButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
      ),
    );
  }
}
