import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';

/// ChatScreen displays the chat messages and an input area.
class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  late AnimationController _heartController;
  OverlayEntry? _heartOverlay;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _heartController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  }

  void _send(ChatProvider provider) {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    provider.sendMessage(text);
    _controller.clear();

    // Wait a tick then scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  // Build a message tile with avatar, bubble, timestamp, and interaction handlers.
  Widget _buildMessageBubble(ChatMessage msg, Animation<double> animation) {
    final isUser = msg.isUser;
    final radius = Radius.circular(16);

    // Bubble decoration: gradient for user, light box for AI
    final bubbleDecoration = BoxDecoration(
      gradient: isUser
          ? const LinearGradient(colors: [Color(0xFF5B8DEF), Color(0xFF3B61D7)])
          : null,
      color: isUser ? null : Theme.of(context).colorScheme.surfaceVariant,
      boxShadow: isUser
          ? null
          : [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
      borderRadius: BorderRadius.only(
        topLeft: radius,
        topRight: radius,
        bottomLeft: isUser ? radius : const Radius.circular(6),
        bottomRight: isUser ? const Radius.circular(6) : radius,
      ),
    );

    final avatar = CircleAvatar(
      radius: 18,
      backgroundColor: isUser ? Colors.indigo : Colors.grey[300],
      child: isUser
          ? const Icon(Icons.person, color: Colors.white, size: 20)
          : const FlutterLogo(size: 20),
    );

    return SizeTransition(
      sizeFactor: animation,
      axisAlignment: 0.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (!isUser) avatar,
            const SizedBox(width: 8),

            // GestureDetector for long-press menu and double-tap like
            Flexible(
              child: GestureDetector(
                onLongPress: () => _showMessageMenu(msg),
                onDoubleTapDown: (details) => _showHeart(details.globalPosition, msg),
                child: Column(
                  crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                      decoration: bubbleDecoration,
                      child: Text(
                        msg.text,
            style: TextStyle(
              color: isUser ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black87,
              fontSize: 16),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (msg.liked) const Icon(Icons.favorite, size: 14, color: Colors.pinkAccent),
                        const SizedBox(width: 6),
                        Text(
                          _formatTime(msg.timestamp),
                          style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),

            const SizedBox(width: 8),
            if (isUser) avatar,
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Chat Companion'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => Provider.of<ChatProvider>(context, listen: false).clear(),
            tooltip: 'Clear chat',
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, provider, _) {
                  final msgs = provider.messages;

                  // Pull-to-refresh mock
                  return RefreshIndicator(
                    onRefresh: () => provider.refresh(),
                    child: AnimatedList(
                      key: _listKey,
                      controller: _scrollController,
                      initialItemCount: msgs.length + (provider.isTyping ? 1 : 0),
                      padding: const EdgeInsets.only(top: 12, bottom: 12),
                      itemBuilder: (context, index, animation) {
                        // If typing indicator should be shown, place it at the end
                        if (index == msgs.length && provider.isTyping) {
                          return FadeTransition(
                            opacity: animation,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                              child: Row(
                                children: [
                                  const CircleAvatar(radius: 14, child: FlutterLogo(size: 14)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surfaceVariant,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text('AI is typing...'),
                                  )
                                ],
                              ),
                            ),
                          );
                        }

                        final msg = msgs[index];
                        return _buildMessageBubble(msg, animation);
                      },
                    ),
                  );
                },
              ),
            ),

            // Input area
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40, maxHeight: 140),
                child: Scrollbar(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 6,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'Type a message',
                      border: InputBorder.none,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
            ),
            Consumer<ChatProvider>(
              builder: (context, provider, _) {
                final canSend = _controller.text.trim().isNotEmpty && !provider.isSending;
                return IconButton(
                  iconSize: 22,
                  color: canSend ? Colors.blueAccent : Colors.grey,
                  icon: provider.isSending
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send),
                  onPressed: canSend ? () => _send(Provider.of<ChatProvider>(context, listen: false)) : null,
                );
              },
            )
          ],
        ),
      ),
    );
  }

  // Show contextual menu on long press with Copy, Delete, Regenerate
  void _showMessageMenu(ChatMessage msg) async {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.copy),
            title: const Text('Copy'),
            onTap: () => Navigator.pop(context, 'copy'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete'),
            onTap: () => Navigator.pop(context, 'delete'),
          ),
          if (!msg.isUser)
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Regenerate'),
              onTap: () => Navigator.pop(context, 'regenerate'),
            ),
        ]),
      ),
    );

    if (action == 'copy') {
      // copy to clipboard
      await Clipboard.setData(ClipboardData(text: msg.text));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
    } else if (action == 'delete') {
      provider.deleteMessage(msg.id);
    } else if (action == 'regenerate') {
      provider.regenerate(msg.id);
    }
  }

  // Show a heart animation on double-tap
  void _showHeart(Offset globalPosition, ChatMessage msg) {
    final provider = Provider.of<ChatProvider>(context, listen: false);
    provider.toggleLike(msg.id);

    // simple ephemeral overlay heart
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    final local = renderBox?.globalToLocal(globalPosition) ?? Offset.zero;

    _heartOverlay?.remove();
    _heartOverlay = OverlayEntry(builder: (context) {
      return Positioned(
        left: local.dx - 20,
        top: local.dy - 30,
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _heartController, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: CurvedAnimation(parent: _heartController, curve: Curves.elasticOut),
            child: const Icon(Icons.favorite, color: Colors.pinkAccent, size: 36),
          ),
        ),
      );
    });
  overlay.insert(_heartOverlay!);
    _heartController.forward(from: 0).then((_) {
      _heartOverlay?.remove();
      _heartOverlay = null;
    });
  }

}
