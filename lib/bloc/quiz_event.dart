part of 'quiz_bloc.dart';

sealed class QuizEvent {}

class StartQuiz extends QuizEvent {
  final List<Question> questions;
  StartQuiz({required this.questions});
}

class AnswerQuestion extends QuizEvent {
  final dynamic answer;
  AnswerQuestion({required this.answer});
}

class NextQuestion extends QuizEvent {}

class PreviousQuestion extends QuizEvent {}

class RestartQuiz extends QuizEvent {}