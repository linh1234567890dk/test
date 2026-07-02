import 'package:flutter/material.dart';
import '../models/question.dart';

class MultipleChoiceWidget extends StatelessWidget {
  final MultipleChoiceQuestionData data;
  final int? selectedIndex;
  final bool? isCorrect;
  final bool showResult;
  final ValueChanged<int> onAnswer;

  const MultipleChoiceWidget({
    super.key,
    required this.data,
    this.selectedIndex,
    this.isCorrect,
    this.showResult = false,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.question,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        ...List.generate(data.options.length, (index) {
          final option = data.options[index];
          final isSelected = selectedIndex == index;
          Color? bgColor;
          Color? borderColor;

          if (showResult) {
            if (index == data.correctIndex) {
              bgColor = Colors.green.shade100;
              borderColor = Colors.green;
            } else if (isSelected && !isCorrect!) {
              bgColor = Colors.red.shade100;
              borderColor = Colors.red;
            }
          } else if (isSelected) {
            bgColor = Colors.blue.shade50;
            borderColor = Colors.blue;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: showResult ? null : () => onAnswer(index),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: borderColor ?? Colors.grey.shade300,
                    width: borderColor != null ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? (showResult && isCorrect == false
                                ? Colors.red
                                : Colors.blue)
                            : Colors.transparent,
                        border: Border.all(
                          color: isSelected
                              ? Colors.transparent
                              : Colors.grey.shade400,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + index),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 16,
                          color: isSelected ? Colors.black87 : Colors.black54,
                        ),
                      ),
                    ),
                    if (showResult && index == data.correctIndex)
                      const Icon(Icons.check_circle, color: Colors.green),
                    if (showResult && isSelected && !isCorrect!)
                      const Icon(Icons.cancel, color: Colors.red),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}