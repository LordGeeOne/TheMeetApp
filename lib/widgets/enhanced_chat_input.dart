import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/enhanced_message.dart';

class EnhancedChatInput extends StatefulWidget {
  final Function(String message) onSendText;
  final Function() onSendVoice;
  final Function() onAttachFile;
  final Function() onTakePhoto;
  final Function() onShareLocation;
  final Function(bool isTyping) onTypingChanged;
  final EnhancedMessage? replyToMessage;
  final Function()? onCancelReply;
  final bool enabled;

  const EnhancedChatInput({
    super.key,
    required this.onSendText,
    required this.onSendVoice,
    required this.onAttachFile,
    required this.onTakePhoto,
    required this.onShareLocation,
    required this.onTypingChanged,
    this.replyToMessage,
    this.onCancelReply,
    this.enabled = true,
  });

  @override
  State<EnhancedChatInput> createState() => _EnhancedChatInputState();
}

class _EnhancedChatInputState extends State<EnhancedChatInput>
    with TickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isTyping = false;
  bool _showAttachmentMenu = false;
  bool _isRecording = false;
  
  late AnimationController _attachmentController;
  late AnimationController _recordingController;
  late Animation<double> _attachmentAnimation;
  late Animation<double> _recordingAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _setupListeners();
  }

  void _setupAnimations() {
    _attachmentController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _recordingController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    _attachmentAnimation = CurvedAnimation(
      parent: _attachmentController,
      curve: Curves.elasticOut,
    );
    _recordingAnimation = CurvedAnimation(
      parent: _recordingController,
      curve: Curves.easeInOut,
    );
  }

  void _setupListeners() {
    _textController.addListener(() {
      final isTyping = _textController.text.trim().isNotEmpty;
      if (isTyping != _isTyping) {
        setState(() {
          _isTyping = isTyping;
        });
        widget.onTypingChanged(isTyping);
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    _attachmentController.dispose();
    _recordingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.grey[900]
            : Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.grey[300]!,
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Reply preview
          if (widget.replyToMessage != null) _buildReplyPreview(),
          
          // Attachment menu
          if (_showAttachmentMenu) _buildAttachmentMenu(),
          
          // Main input area
          _buildMainInput(),
        ],
      ),
    );
  }

  Widget _buildReplyPreview() {
    final replyMessage = widget.replyToMessage!;
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(
          left: BorderSide(
            color: Theme.of(context).colorScheme.secondary,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.reply,
            size: 16,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to ${replyMessage.senderName}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _getMessagePreview(replyMessage),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: widget.onCancelReply,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentMenu() {
    return AnimatedBuilder(
      animation: _attachmentAnimation,
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildAttachmentOption(
              icon: Icons.camera_alt,
              label: 'Camera',
              color: Colors.green,
              onTap: () {
                _hideAttachmentMenu();
                widget.onTakePhoto();
              },
            ),
            _buildAttachmentOption(
              icon: Icons.photo_library,
              label: 'Gallery',
              color: Colors.blue,
              onTap: () {
                _hideAttachmentMenu();
                widget.onAttachFile();
              },
            ),
            _buildAttachmentOption(
              icon: Icons.insert_drive_file,
              label: 'File',
              color: Colors.orange,
              onTap: () {
                _hideAttachmentMenu();
                widget.onAttachFile();
              },
            ),
            _buildAttachmentOption(
              icon: Icons.location_on,
              label: 'Location',
              color: Colors.red,
              onTap: () {
                _hideAttachmentMenu();
                widget.onShareLocation();
              },
            ),
          ],
        ),
      ),
      builder: (context, child) {
        return Transform.scale(
          scale: _attachmentAnimation.value,
          child: Opacity(
            opacity: _attachmentAnimation.value,
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildMainInput() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Attachment button
          IconButton(
            icon: AnimatedRotation(
              turns: _showAttachmentMenu ? 0.125 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.add),
            ),
            onPressed: _toggleAttachmentMenu,
            color: Theme.of(context).colorScheme.secondary,
          ),
          
          // Text input
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey[800]
                    : Colors.grey[100],
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                enabled: widget.enabled,
                decoration: InputDecoration(
                  hintText: _getHintText(),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                onSubmitted: _isTyping ? (_) => _sendTextMessage() : null,
              ),
            ),
          ),
          
          const SizedBox(width: 8),
          
          // Send/Voice button
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _isTyping
                ? _buildSendButton()
                : _buildVoiceButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildSendButton() {
    return Material(
      key: const ValueKey('send'),
      color: Theme.of(context).colorScheme.secondary,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: widget.enabled ? _sendTextMessage : null,
        customBorder: const CircleBorder(),
        child: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: const Icon(
            Icons.send_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceButton() {
    return Material(
      key: const ValueKey('voice'),
      color: _isRecording
          ? Colors.red
          : Theme.of(context).colorScheme.secondary,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: widget.enabled ? _toggleVoiceRecording : null,
        customBorder: const CircleBorder(),
        child: AnimatedBuilder(
          animation: _recordingAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _isRecording ? (1.0 + _recordingAnimation.value * 0.1) : 1.0,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: Icon(
                  _isRecording ? Icons.stop : Icons.mic,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _getHintText() {
    if (!widget.enabled) {
      return 'Chat is disabled';
    }
    if (widget.replyToMessage != null) {
      return 'Reply to ${widget.replyToMessage!.senderName}...';
    }
    return 'Type a message...';
  }

  String _getMessagePreview(EnhancedMessage message) {
    switch (message.type) {
      case MessageType.text:
        return message.content;
      case MessageType.image:
        return '📷 Photo';
      case MessageType.voice:
        return '🎵 Voice message';
      case MessageType.video:
        return '🎬 Video';
      case MessageType.location:
        return '📍 Location';
      case MessageType.file:
        return '📎 File';
      case MessageType.system:
        return message.content;
    }
  }

  void _sendTextMessage() {
    final text = _textController.text.trim();
    if (text.isNotEmpty && widget.enabled) {
      widget.onSendText(text);
      _textController.clear();
      _focusNode.requestFocus();
    }
  }

  void _toggleAttachmentMenu() {
    setState(() {
      _showAttachmentMenu = !_showAttachmentMenu;
    });
    
    if (_showAttachmentMenu) {
      _attachmentController.forward();
      _focusNode.unfocus();
    } else {
      _attachmentController.reverse();
    }
  }

  void _hideAttachmentMenu() {
    if (_showAttachmentMenu) {
      setState(() {
        _showAttachmentMenu = false;
      });
      _attachmentController.reverse();
    }
  }

  void _toggleVoiceRecording() {
    setState(() {
      _isRecording = !_isRecording;
    });
    
    if (_isRecording) {
      _recordingController.repeat(reverse: true);
      HapticFeedback.mediumImpact();
      // Start recording logic here
    } else {
      _recordingController.stop();
      _recordingController.reset();
      HapticFeedback.lightImpact();
      widget.onSendVoice();
    }
  }
}
