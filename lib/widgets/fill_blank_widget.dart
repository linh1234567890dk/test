import 'package:flutter/material.dart';
import '../models/question.dart';

class FillBlankWidget extends StatefulWidget {
  final FillInBlankQuestionData data;
  final String? currentAnswer;
  final bool? isCorrect;
  final bool showResult;
  final ValueChanged<String> onAnswer;

  const FillBlankWidget({
    super.key,
    required this.data,
    this.currentAnswer,
    this.isCorrect,
    this.showResult = false,
    required this.onAnswer,
  });

  @override
  State<FillBlankWidget> createState() => _FillBlankWidgetState();
}

class _FillBlankWidgetState extends State<FillBlankWidget> {
  late TextEditingController _controller;
  bool _isSubmitted = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentAnswer ?? '');
    _isSubmitted = widget.currentAnswer != null;
  }

  @override
  void didUpdateWidget(FillBlankWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentAnswer != oldWidget.currentAnswer) {
      _isSubmitted = widget.currentAnswer != null;
      _controller.text = widget.currentAnswer ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitAnswer() {
    if (_controller.text.trim().isEmpty) return;
    _isSubmitted = true;
    widget.onAnswer(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.data.question,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _controller,
          enabled: !widget.showResult && !_isSubmitted,
          decoration: InputDecoration(
            hintText: 'Nhập câu trả lời của bạn...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: widget.showResult
                ? (widget.isCorrect!
                    ? Colors.green.shade50
                    : Colors.red.shade50)
                : (_isSubmitted
                    ? Colors.blue.shade50
                    : Colors.grey.shade50),
            suffixIcon: widget.showResult
                ? Icon(
                    widget.isCorrect!
                        ? Icons.check_circle
                        : Icons.cancel,
                    color: widget.isCorrect! ? Colors.green : Colors.red,
                  )
                : (_isSubmitted
                    ? const Icon(Icons.check_circle, color: Colors.blue)
                    : null),
          ),
          style: const TextStyle(fontSize: 16),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        if (!widget.showResult && !_isSubmitted)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed:
                  _controller.text.trim().isEmpty ? null : _submitAnswer,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Xác nhận',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        if (widget.showResult && !widget.isCorrect!)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Đáp án đúng: ${widget.data.correctAnswer}',
              style: const TextStyle(
                color: Colors.green,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}