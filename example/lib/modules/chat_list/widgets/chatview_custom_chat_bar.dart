import 'dart:async';
import 'dart:io';

import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:chatview/chatview.dart';
import 'package:chatview_connect/chatview_connect.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../values/app_colors.dart';
import '../../../values/icons.dart';

class ChatViewCustomChatBar extends StatefulWidget {
  const ChatViewCustomChatBar({
    required this.chatController,
    required this.replyMessage,
    required this.editingMessage,
    this.onAttachPressed,
    this.onSendTap,
    super.key,
  });

  final ChatManager chatController;
  final ReplyMessage replyMessage;

  /// The message being edited, or `null` when a new message is written.
  final ValueNotifier<Message?> editingMessage;
  final VoidCallback? onAttachPressed;
  final void Function(String, ReplyMessage, MessageType)? onSendTap;

  @override
  State<ChatViewCustomChatBar> createState() => _ChatViewCustomChatBarState();
}

class _ChatViewCustomChatBarState extends State<ChatViewCustomChatBar> {
  final Debouncer debouncer = Debouncer(const Duration(seconds: 1));

  RecorderController? controller;

  final voiceRecordingConfig = const VoiceRecordingConfig();
  final isRecording = ValueNotifier(false);

  /// Whether `record()` is still being awaited.
  bool _isStartingRecording = false;

  /// Whether `stop()` is still being awaited.
  bool _isStoppingRecording = false;

  final _focusNode = FocusNode();
  final _textController = TextEditingController();
  final _hasTextNotifier = ValueNotifier<bool>(false);

  ReplyMessage get _replyMessage => widget.replyMessage;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && (Platform.isIOS || Platform.isAndroid || Platform.isMacOS)) {
      controller = RecorderController();
    }
    _textController.addListener(_onTextChanged);
    widget.editingMessage.addListener(_onEditingMessageChanged);
  }

  @override
  void didUpdateWidget(ChatViewCustomChatBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Replying to a message cancels the edit.
    if (oldWidget.replyMessage.message.isEmpty &&
        _replyMessage.message.isNotEmpty &&
        widget.editingMessage.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.editingMessage.value = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final repliedUser = _replyMessage.replyTo.isNotEmpty
        ? widget.chatController.getUserFromId(_replyMessage.replyTo)
        : null;
    String replyTo =
        _replyMessage.replyTo == widget.chatController.currentUser.id
        ? PackageStrings.currentLocale.you
        : repliedUser?.name ?? '';
    return Container(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder(
              valueListenable: widget.editingMessage,
              builder: (_, editingMessage, _) => editingMessage == null
                  ? const SizedBox.shrink()
                  : Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.edit),
                        title: Text(PackageStrings.currentLocale.editing),
                        subtitle: Text(
                          editingMessage.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          onPressed: () => widget.editingMessage.value = null,
                          icon: SvgPicture.asset(AppIcons.closeCircular),
                        ),
                      ),
                    ),
            ),
            if (_replyMessage.message.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 7.5, 7.5),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppColors.replyLineColor, width: 4),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            replyTo,
                            style: const TextStyle(
                              fontStyle: FontStyle.normal,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              height: 1.3571428571,
                              letterSpacing: -0.01,
                              color: Color(0xFFD42A66),
                            ),
                          ),
                          const SizedBox(height: 1.5),
                          Text(
                            _replyMessage.message,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.33,
                              color: Color(0xFF0A0A0A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox.square(
                      dimension: 32,
                      child: IconButton(
                        onPressed: () =>
                            ChatView.closeReplyMessageView(context),
                        padding: EdgeInsets.zero,
                        icon: SvgPicture.asset(AppIcons.closeCircular),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 5.5, 9, 5.5),
              child: ValueListenableBuilder(
                valueListenable: isRecording,
                builder: (context, isRecordingValue, _) => Row(
                  children: <Widget>[
                    if (!isRecordingValue) ...[
                      SizedBox.square(
                        dimension: 32,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: widget.onAttachPressed,
                          icon: SvgPicture.asset(AppIcons.plus),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(15)),
                          border: Border.fromBorderSide(
                            BorderSide(width: 0.33, color: Color(0xFFB2B2B2)),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isRecordingValue &&
                                controller != null &&
                                !kIsWeb)
                              Expanded(
                                child: AudioWaveforms(
                                  size: const Size(double.maxFinite, 50),
                                  recorderController: controller!,
                                  margin: voiceRecordingConfig.margin,
                                  padding:
                                      voiceRecordingConfig.padding ??
                                      const EdgeInsets.symmetric(horizontal: 5),
                                  decoration:
                                      voiceRecordingConfig.decoration ??
                                      BoxDecoration(
                                        color: voiceRecordingConfig
                                            .backgroundColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                  waveStyle:
                                      voiceRecordingConfig.waveStyle ??
                                      WaveStyle(
                                        extendWaveform: true,
                                        showMiddleLine: false,
                                        waveColor:
                                            voiceRecordingConfig
                                                .waveStyle
                                                ?.waveColor ??
                                            Colors.black,
                                      ),
                                ),
                              )
                            else
                              Expanded(
                                child: TextField(
                                  maxLines: null,
                                  focusNode: _focusNode,
                                  controller: _textController,
                                  textAlignVertical: TextAlignVertical.bottom,
                                  onChanged: (value) {
                                    debouncer.run(
                                      onComplete: () =>
                                          widget.chatController.onMessageTyping(
                                            TypeWriterStatus.typed,
                                          ),
                                      onInterrupt: () =>
                                          widget.chatController.onMessageTyping(
                                            TypeWriterStatus.typing,
                                          ),
                                    );
                                  },
                                  style: const TextStyle(
                                    fontSize: 16,
                                    letterSpacing: -0.02,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.fromLTRB(
                                      10,
                                      4,
                                      16,
                                      4,
                                    ),
                                    hintStyle: TextStyle(
                                      color: Color(0xFF999999),
                                      fontSize: 16,
                                    ),
                                  ),
                                  onSubmitted: (_) => _sendMessage(),
                                ),
                              ),
                            if (!isRecordingValue) ...[
                              SizedBox.square(
                                dimension: 24,
                                child: EmojiPickerActionButton(
                                  context: context,
                                  style: IconButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                  ),
                                  icon: SvgPicture.asset(AppIcons.sticker),
                                  onPressed: (emoji, _) {
                                    if (emoji?.isEmpty ?? true) return;
                                    _textController.text =
                                        _textController.text + emoji!;
                                  },
                                ),
                              ),
                              const SizedBox(width: 9),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    AnimatedSize(
                      alignment: Alignment.centerRight,
                      curve: Curves.easeInOut,
                      duration: const Duration(milliseconds: 400),
                      child: ValueListenableBuilder(
                        valueListenable: _hasTextNotifier,
                        builder: (_, hasText, _) {
                          if (isRecordingValue) {
                            return Row(
                              children: [
                                SizedBox.square(
                                  dimension: 32,
                                  child: IconButton(
                                    onPressed: _cancelRecording,
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.stop_circle_outlined,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                SizedBox.square(
                                  dimension: 32,
                                  child: IconButton(
                                    onPressed: _recordOrStop,
                                    padding: EdgeInsets.zero,
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.uiTwoGreen,
                                    ),
                                    icon: SvgPicture.asset(AppIcons.send),
                                  ),
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: hasText
                                ? [
                                    SizedBox.square(
                                      dimension: 32,
                                      child: IconButton(
                                        onPressed: _sendMessage,
                                        padding: EdgeInsets.zero,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppColors.uiTwoGreen,
                                        ),
                                        icon: SvgPicture.asset(AppIcons.send),
                                      ),
                                    ),
                                  ]
                                : [
                                    SizedBox.square(
                                      dimension: 32,
                                      child: CameraActionButton(
                                        icon: SvgPicture.asset(
                                          AppIcons.cameraOutline,
                                        ),
                                        style: IconButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                        ),
                                        onPressed: (path, _) {
                                          if (path?.isEmpty ?? true) return;
                                          widget.editingMessage.value = null;
                                          ChatView.closeReplyMessageView(
                                            context,
                                          );
                                          widget.onSendTap?.call(
                                            path!,
                                            _replyMessage,
                                            MessageType.image,
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    SizedBox.square(
                                      dimension: 32,
                                      child: IconButton(
                                        onPressed: _recordOrStop,
                                        padding: EdgeInsets.zero,
                                        icon: SvgPicture.asset(AppIcons.mic),
                                      ),
                                    ),
                                  ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    debouncer.dispose();
    final recorder = controller;
    // While starting or stopping, `_recordOrStop` or `_stopRecording` disposes
    // the recorder instead.
    if (recorder != null && !_isStartingRecording && !_isStoppingRecording) {
      if (isRecording.value) {
        unawaited(_discardRecording(recorder));
      } else {
        recorder.dispose();
      }
    }
    widget.editingMessage.removeListener(_onEditingMessageChanged);
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    _hasTextNotifier.value = _textController.text.trim().isNotEmpty;
  }

  void _onEditingMessageChanged() {
    final message = widget.editingMessage.value;
    _textController.text = message?.message ?? '';
    if (message == null) return;
    ChatView.closeReplyMessageView(context);
    _focusNode.requestFocus();
  }

  Future<void> _cancelRecording() async {
    if (!isRecording.value || _isStoppingRecording) return;
    await _deleteRecording(await _stopRecording());
    isRecording.value = false;
  }

  Future<String?> _stopRecording() async {
    _isStoppingRecording = true;
    try {
      return await controller?.stop();
    } finally {
      _isStoppingRecording = false;
      // Closed while stopping.
      if (!mounted) controller?.dispose();
    }
  }

  /// Stops a recording that can no longer be sent because the screen was
  /// closed, and deletes its file.
  Future<void> _discardRecording(RecorderController recorder) async {
    try {
      await _deleteRecording(await recorder.stop());
    } finally {
      recorder.dispose();
    }
  }

  Future<void> _deleteRecording(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isNotEmpty) {
      if (widget.editingMessage.value case final message?) {
        // Clears the text field too.
        widget.editingMessage.value = null;
        if (text != message.message) unawaited(_saveEdit(message, text));
        return;
      }
      ChatView.closeReplyMessageView(context);
      widget.onSendTap?.call(text, _replyMessage, MessageType.text);
      _textController.clear();
      _hasTextNotifier.value = false;
    }
  }

  Future<void> _saveEdit(Message message, String text) async {
    try {
      await widget.chatController.onEditTap(
        message,
        message.copyWith(message: text),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save the edited message")),
      );
      // Bring the edit back, unless the user already started something else.
      if (widget.editingMessage.value == null &&
          _textController.text.isEmpty &&
          _replyMessage.message.isEmpty) {
        widget.editingMessage.value = message;
        _textController.text = text;
      }
    }
  }

  Future<void> _recordOrStop() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Voice recording is not supported on web'),
        ),
      );
      return;
    }

    // A second tap would start a second recording, or send this one twice.
    if (_isStartingRecording || _isStoppingRecording) return;

    if (!isRecording.value) {
      _isStartingRecording = true;
      try {
        await controller?.record(
          recorderSettings: voiceRecordingConfig.recorderSettings,
        );
      } catch (_) {
        if (!mounted) controller?.dispose();
        rethrow;
      } finally {
        _isStartingRecording = false;
      }
      if (!mounted) {
        // Closed while starting: stop it, or the microphone stays on.
        final recorder = controller;
        if (recorder != null) await _discardRecording(recorder);
        return;
      }
      // Stays false when the microphone permission is denied.
      isRecording.value = controller?.isRecording ?? false;
    } else {
      final path = await _stopRecording();
      if (!mounted) {
        await _deleteRecording(path);
        return;
      }
      isRecording.value = false;
      if (path?.isEmpty ?? true) return;
      widget.editingMessage.value = null;
      ChatView.closeReplyMessageView(context);
      widget.onSendTap?.call(path!, _replyMessage, MessageType.voice);
    }
  }
}

class Debouncer {
  Debouncer(this.duration);

  final Duration duration;
  Timer? _debounce;

  void run({required VoidCallback onComplete, VoidCallback? onInterrupt}) {
    if (_debounce?.isActive ?? false) {
      onInterrupt?.call();
      _debounce?.cancel();
    }
    _debounce = Timer(duration, onComplete);
  }

  void dispose() {
    _debounce?.cancel();
  }
}
