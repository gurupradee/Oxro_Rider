import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';

import '../../data/demo_catalog.dart';
import '../../data/models.dart';
import '../../ui/components.dart';
import '../../ui/theme.dart';
import 'delivery_help.dart';

class DeliveryContactChat extends StatefulWidget {
  const DeliveryContactChat({
    super.key,
    required this.order,
    required this.recipient,
    this.details,
    this.canCall = true,
    this.history = const [],
    this.onSendMessage,
  });

  final DeliveryOrder order;
  final DeliveryChatRecipient recipient;
  final Widget? details;
  final bool canCall;
  final List<DeliveryChatMessage> history;
  final Future<bool> Function(String)? onSendMessage;

  @override
  State<DeliveryContactChat> createState() => _DeliveryContactChatState();
}

class _DeliveryContactChatState extends State<DeliveryContactChat>
    with AutomaticKeepAliveClientMixin {
  final _draft = TextEditingController();
  final _messagesScroll = ScrollController();
  final _chatKey = GlobalKey();
  bool _expanded = false;
  bool _sending = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(covariant DeliveryContactChat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.history.length > oldWidget.history.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _messagesScroll.hasClients) {
          _messagesScroll.animateTo(
            0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    _messagesScroll.dispose();
    super.dispose();
  }

  void _toggleChat() {
    if (_expanded) FocusScope.of(context).unfocus();
    setState(() => _expanded = !_expanded);
    if (!_expanded) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatContext = _chatKey.currentContext;
      if (chatContext != null) {
        Scrollable.ensureVisible(
          chatContext,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String value, {bool fromComposer = false}) async {
    final text = value.trim();
    final send = widget.onSendMessage;
    if (_sending || send == null || text.isEmpty) return;
    setState(() => _sending = true);
    try {
      final sent = await send(text);
      if (mounted && sent && fromComposer && _draft.text.trim() == text) {
        _draft.clear();
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final recipient = widget.recipient;
    final name = switch (recipient) {
      DeliveryChatRecipient.restaurant => widget.order.restaurant,
      DeliveryChatRecipient.customer => widget.order.customer,
    };
    final contactButtonStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.details case final details?) ...[
                details,
                const Divider(height: 24),
              ],
              Row(
                children: [
                  Flexible(
                    child: OutlinedButton.icon(
                      style: contactButtonStyle,
                      onPressed: widget.canCall
                          ? () => contactPreview(context, name)
                          : null,
                      icon: const Icon(Icons.call_outlined),
                      label: OxroText('Call ${recipient.label}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: _expanded ? 'Hide Chat' : 'Open Chat',
                    child: OutlinedButton.icon(
                      style: contactButtonStyle,
                      onPressed: _toggleChat,
                      icon: Icon(
                        _expanded
                            ? Icons.expand_less
                            : Icons.chat_bubble_outline_rounded,
                      ),
                      label: const OxroText('Chat'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_expanded) ...[gap12, _conversation()],
      ],
    );
  }

  Widget _conversation() {
    final recipient = widget.recipient;
    final incoming = switch (recipient) {
      DeliveryChatRecipient.restaurant => widget.order.restaurantMessages,
      DeliveryChatRecipient.customer => widget.order.customerMessages,
    };
    final messages = [
      for (final text in incoming)
        if (text.trim().isNotEmpty) DeliveryChatMessage(text.trim()),
      ...widget.history,
    ];
    final quickMessages = demoChatReplies[recipient]!.keys;
    final canSend = !_sending && widget.onSendMessage != null;

    return Panel(
      key: _chatKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('${recipient.label} Chat', trailing: const Tag('Demo')),
          gap12,
          if (messages.isEmpty)
            const Muted('No messages yet.')
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 190),
              child: ListView.separated(
                controller: _messagesScroll,
                primary: false,
                shrinkWrap: true,
                reverse: true,
                padding: EdgeInsets.zero,
                itemCount: messages.length,
                separatorBuilder: (_, _) => gap8,
                itemBuilder: (_, index) => _MessageBubble(
                  message: messages[messages.length - index - 1],
                  recipient: recipient,
                ),
              ),
            ),
          gap12,
          const Heading('Quick messages', size: 13),
          gap4,
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final message in quickMessages)
                ActionChip(
                  label: OxroText(message),
                  onPressed: canSend ? () => _send(message) : null,
                ),
            ],
          ),
          gap12,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: _draft,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (text) => _send(text, fromComposer: true),
                  decoration: const InputDecoration(
                    label: OxroText('Message'),
                    hint: OxroText('Type a message'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder(
                valueListenable: _draft,
                builder: (context, draft, _) => IconButton.filled(
                  tooltip: 'Send message',
                  onPressed: canSend && draft.text.trim().isNotEmpty
                      ? () => _send(draft.text, fromComposer: true)
                      : null,
                  icon: const Icon(Icons.send_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.recipient});

  final DeliveryChatMessage message;
  final DeliveryChatRecipient recipient;

  @override
  Widget build(BuildContext context) {
    final outgoing = message.fromRider;
    final colors = context.colors;
    final foreground = outgoing ? colors.onPrimary : colors.onSurface;

    return FractionallySizedBox(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      widthFactor: .88,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: outgoing ? colors.primary : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Heading(
                outgoing ? 'You' : recipient.label,
                size: 12,
                color: foreground,
              ),
              gap4,
              OxroText(message.text, style: TextStyle(color: foreground)),
            ],
          ),
        ),
      ),
    );
  }
}
