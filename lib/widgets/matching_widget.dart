import 'package:flutter/material.dart';
import '../models/question.dart';

class MatchingWidget extends StatefulWidget {
  final MatchingQuestionData data;
  final Map<String, String>? currentAnswer;
  final bool? isCorrect;
  final bool showResult;
  final ValueChanged<Map<String, String>> onAnswer;

  const MatchingWidget({
    super.key,
    required this.data,
    this.currentAnswer,
    this.isCorrect,
    this.showResult = false,
    required this.onAnswer,
  });

  @override
  State<MatchingWidget> createState() => _MatchingWidgetState();
}

class _MatchingWidgetState extends State<MatchingWidget> {
  late Map<String, String?> _selections; // left -> right (null = chưa chọn)
  bool _isSubmitted = false;

  @override
  void initState() {
    super.initState();
    _selections = {
      for (final pair in widget.data.pairs) pair.left: widget.currentAnswer?[pair.left],
    };
    _isSubmitted = widget.currentAnswer != null;
  }

  @override
  void didUpdateWidget(MatchingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentAnswer != oldWidget.currentAnswer) {
      _isSubmitted = widget.currentAnswer != null;
      _selections = {
        for (final pair in widget.data.pairs) pair.left: widget.currentAnswer?[pair.left],
      };
    }
  }

  Set<String> get _selectedValues {
    return _selections.values.where((v) => v != null).cast<String>().toSet();
  }

  void _onSelect(String left, String right) {
    if (widget.showResult || _isSubmitted) return;

    setState(() {
      final currentValue = _selections[left];

      // Click vào chính option đang chọn -> bỏ chọn
      if (currentValue == right) {
        _selections[left] = null;
        return;
      }

      // Nếu right đã được chọn bởi left khác -> bỏ cái cũ
      final existingLeft = _selections.entries
          .where((e) => e.value == right && e.key != left)
          .map((e) => e.key)
          .firstOrNull;
      if (existingLeft != null) {
        _selections[existingLeft] = null;
      }

      _selections[left] = right;
    });
  }

  void _submitAnswer() {
    final answer = _selections
        .entries
        .where((e) => e.value != null)
        .map((e) => MapEntry(e.key, e.value!));
    if (answer.length != widget.data.pairs.length) return;

    _isSubmitted = true;
    widget.onAnswer(Map.fromEntries(answer));
  }

  bool get _allSelected =>
      _selections.values.where((v) => v != null).length == widget.data.pairs.length;

  @override
  Widget build(BuildContext context) {
    final allRightOptions = widget.data.pairs.map((p) => p.right).toList();
    final selectedValues = _selectedValues;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.data.question,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        if (!widget.showResult && !_isSubmitted)
          Container(
            padding: const EdgeInsets.all(8),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.blue.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chọn đáp án phù hợp cho mỗi mục bên trái',
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ...List.generate(widget.data.pairs.length, (index) {
          final pair = widget.data.pairs[index];
          final selectedValue = _selections[pair.left];

          Color? rowBg;
          Color? rowBorder;

          if (widget.showResult) {
            if (selectedValue == pair.right) {
              rowBg = Colors.green.shade50;
              rowBorder = Colors.green;
            } else if (selectedValue != null) {
              rowBg = Colors.red.shade50;
              rowBorder = Colors.red;
            }
          } else if (_isSubmitted) {
            rowBg = Colors.blue.shade50;
            rowBorder = Colors.blue.shade200;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              decoration: BoxDecoration(
                color: rowBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: rowBorder ?? Colors.grey.shade200,
                  width: rowBorder != null ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  // Left item
                  Container(
                    width: 120,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(11),
                        bottomLeft: Radius.circular(11),
                      ),
                    ),
                    child: Text(
                      pair.left,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Arrow
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: selectedValue != null
                          ? Colors.indigo
                          : Colors.grey.shade400,
                    ),
                  ),
                  // Right side
                  Expanded(
                    child: widget.showResult
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    selectedValue ?? '',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: selectedValue == pair.right
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Icon(
                                  selectedValue == pair.right
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  color: selectedValue == pair.right
                                      ? Colors.green
                                      : Colors.red,
                                  size: 20,
                                ),
                              ],
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _buildSelector(
                              pair.left,
                              selectedValue,
                              allRightOptions,
                              selectedValues,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        if (!widget.showResult && !_isSubmitted)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _allSelected ? _submitAnswer : null,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _allSelected ? 'Xác nhận' : 'Chọn hết các đáp án để xác nhận',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        if (!widget.showResult && _isSubmitted)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Đã trả lời',
                  style: TextStyle(
                    color: Colors.blue.shade700,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        if (widget.showResult && !widget.isCorrect!)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đáp án đúng:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                ...widget.data.pairs.map((pair) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${pair.left} → ${pair.right}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 14,
                        ),
                      ),
                    )),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSelector(
    String left,
    String? selectedValue,
    List<String> allOptions,
    Set<String> selectedValues,
  ) {
    // Các option có thể chọn: tất cả, nhưng option đã chọn bởi người khác bị disabled
    final availableOptions = allOptions.map((option) {
      final isSelectedByOther = selectedValues.contains(option) && option != selectedValue;
      final isCurrentSelection = option == selectedValue;
      return _OptionData(
        value: option,
        isSelectedByOther: isSelectedByOther,
        isCurrentSelection: isCurrentSelection,
      );
    }).toList();

    return PopupMenuButton<String>(
      initialValue: selectedValue,
      enabled: !_isSubmitted,
      onSelected: (value) => _onSelect(left, value),
      offset: const Offset(0, 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selectedValue != null ? Colors.indigo.shade50 : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selectedValue != null ? Colors.indigo.shade200 : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedValue ?? 'Chọn...',
                style: TextStyle(
                  fontSize: 14,
                  color: selectedValue != null ? Colors.indigo.shade700 : Colors.grey,
                  fontWeight: selectedValue != null ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: Colors.grey.shade600,
              size: 22,
            ),
          ],
        ),
      ),
      itemBuilder: (context) {
        final items = <PopupMenuEntry<String>>[];

        // Nếu đã chọn, thêm "Bỏ chọn" ở đầu
        if (selectedValue != null) {
          items.add(
            PopupMenuItem<String>(
              value: selectedValue,
              child: Row(
                children: [
                  Icon(Icons.remove_circle_outline, size: 18, color: Colors.red.shade400),
                  const SizedBox(width: 10),
                  Text(
                    'Bỏ chọn',
                    style: TextStyle(
                      color: Colors.red.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
          items.add(const PopupMenuDivider(height: 1));
        }

        for (final opt in availableOptions) {
          if (opt.isCurrentSelection) continue; // đã hiển thị ở "Bỏ chọn"

          items.add(
            PopupMenuItem<String>(
              value: opt.value,
              enabled: !opt.isSelectedByOther,
              child: Row(
                children: [
                  if (opt.isSelectedByOther) ...[
                    Icon(Icons.lock, size: 16, color: Colors.grey.shade400),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      opt.value,
                      style: TextStyle(
                        fontSize: 14,
                        color: opt.isSelectedByOther
                            ? Colors.grey.shade400
                            : Colors.black87,
                      ),
                    ),
                  ),
                  if (opt.isSelectedByOther)
                    Text(
                      'đã chọn',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade400,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        return items;
      },
    );
  }
}

class _OptionData {
  final String value;
  final bool isSelectedByOther;
  final bool isCurrentSelection;

  const _OptionData({
    required this.value,
    required this.isSelectedByOther,
    required this.isCurrentSelection,
  });
}