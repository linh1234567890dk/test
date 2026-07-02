import 'quiz_type.dart';

class MultipleChoiceQuestionData {
  final String question;
  final List<String> options;
  final int correctIndex;

  MultipleChoiceQuestionData({
    required this.question,
    required this.options,
    required this.correctIndex,
  });
}

class FillInBlankQuestionData {
  final String question;
  final String correctAnswer;

  FillInBlankQuestionData({
    required this.question,
    required this.correctAnswer,
  });
}

class MatchingPair {
  final String left;
  final String right;

  MatchingPair({required this.left, required this.right});
}

class MatchingQuestionData {
  final String question;
  final List<MatchingPair> pairs;

  MatchingQuestionData({
    required this.question,
    required this.pairs,
  });
}

class Question {
  final String id;
  final QuizType type;
  final dynamic data; // MultipleChoiceQuestionData | FillInBlankQuestionData | MatchingQuestionData

  Question({
    required this.id,
    required this.type,
    required this.data,
  });
}