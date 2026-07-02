part of 'quiz_bloc.dart';

enum QuizStatus { initial, inProgress, finished }

class QuizState {
  final QuizStatus status;
  final List<Question> questions;
  final int currentIndex;
  final Map<String, dynamic> answers; // questionId -> answer
  final Map<String, bool> results; // questionId -> isCorrect
  final int score;

  QuizState({
    this.status = QuizStatus.initial,
    this.questions = const [],
    this.currentIndex = 0,
    this.answers = const {},
    this.results = const {},
    this.score = 0,
  });

  QuizState copyWith({
    QuizStatus? status,
    List<Question>? questions,
    int? currentIndex,
    Map<String, dynamic>? answers,
    Map<String, bool>? results,
    int? score,
  }) {
    return QuizState(
      status: status ?? this.status,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      answers: answers ?? this.answers,
      results: results ?? this.results,
      score: score ?? this.score,
    );
  }

  Question get currentQuestion => questions[currentIndex];
  bool get hasNext => currentIndex < questions.length - 1;
  bool get hasPrevious => currentIndex > 0;
}