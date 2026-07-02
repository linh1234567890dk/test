import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/quiz_bloc.dart';
import '../models/quiz_type.dart';
import '../models/question.dart';
import '../widgets/multiple_choice_widget.dart';
import '../widgets/fill_blank_widget.dart';
import '../widgets/matching_widget.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuizBloc, QuizState>(
      builder: (context, state) {
        final question = state.currentQuestion;
        final currentAnswer = state.answers[question.id];
        final isCorrect = state.results[question.id];
        final hasAnswer = state.answers.containsKey(question.id);

        return Scaffold(
          appBar: AppBar(
            title: Text('Câu ${state.currentIndex + 1}/${state.questions.length}'),
            centerTitle: true,
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            actions: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Text(
                    '${state.score} đúng',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Progress bar
              LinearProgressIndicator(
                value: (state.currentIndex + 1) / state.questions.length,
                backgroundColor: Colors.grey.shade200,
              ),
              // Question type badge
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    _buildTypeBadge(question.type),
                    const Spacer(),
                    if (hasAnswer)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Text(
                          'Đã trả lời',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Question content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildQuestionWidget(
                    context,
                    question,
                    currentAnswer,
                    isCorrect,
                    hasAnswer,
                  ),
                ),
              ),
              // Navigation buttons
              _buildBottomNavigation(context, state, hasAnswer),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTypeBadge(QuizType type) {
    final Map<QuizType, Map<String, dynamic>> typeInfo = {
      QuizType.multipleChoice: {
        'label': 'Chọn đáp án',
        'icon': Icons.radio_button_checked,
        'color': Colors.blue,
      },
      QuizType.fillInBlank: {
        'label': 'Điền vào chỗ trống',
        'icon': Icons.edit,
        'color': Colors.orange,
      },
      QuizType.matching: {
        'label': 'Nối cặp',
        'icon': Icons.compare_arrows,
        'color': Colors.purple,
      },
    };

    final info = typeInfo[type]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (info['color'] as Color).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: (info['color'] as Color).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(info['icon'] as IconData, size: 16, color: info['color']),
          const SizedBox(width: 4),
          Text(
            info['label'] as String,
            style: TextStyle(
              color: info['color'],
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionWidget(
    BuildContext context,
    Question question,
    dynamic currentAnswer,
    bool? isCorrect,
    bool hasAnswer,
  ) {
    switch (question.type) {
      case QuizType.multipleChoice:
        final data = question.data as MultipleChoiceQuestionData;
        return MultipleChoiceWidget(
          data: data,
          selectedIndex: currentAnswer as int?,
          isCorrect: isCorrect,
          showResult: hasAnswer,
          onAnswer: (index) {
            context.read<QuizBloc>().add(AnswerQuestion(answer: index));
          },
        );
      case QuizType.fillInBlank:
        final data = question.data as FillInBlankQuestionData;
        return FillBlankWidget(
          data: data,
          currentAnswer: currentAnswer as String?,
          isCorrect: isCorrect,
          showResult: hasAnswer,
          onAnswer: (value) {
            context.read<QuizBloc>().add(AnswerQuestion(answer: value));
          },
        );
      case QuizType.matching:
        final data = question.data as MatchingQuestionData;
        return MatchingWidget(
          data: data,
          currentAnswer: currentAnswer as Map<String, String>?,
          isCorrect: isCorrect,
          showResult: hasAnswer,
          onAnswer: (value) {
            context.read<QuizBloc>().add(AnswerQuestion(answer: value));
          },
        );
    }
  }

  Widget _buildBottomNavigation(
    BuildContext context,
    QuizState state,
    bool hasAnswer,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Previous button
          if (state.hasPrevious)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  context.read<QuizBloc>().add(PreviousQuestion());
                },
                icon: const Icon(Icons.arrow_back),
                label: const Text('Trước'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          if (state.hasPrevious) const SizedBox(width: 12),
          // Next/Finish button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                context.read<QuizBloc>().add(NextQuestion());
              },
              icon: Icon(state.hasNext ? Icons.arrow_forward : Icons.check),
              label: Text(state.hasNext ? 'Tiếp' : 'Xem kết quả'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}