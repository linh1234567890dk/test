import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/quiz_type.dart';
import '../models/question.dart';

part 'quiz_event.dart';
part 'quiz_state.dart';

class QuizBloc extends Bloc<QuizEvent, QuizState> {
  QuizBloc() : super(QuizState()) {
    on<StartQuiz>(_onStartQuiz);
    on<AnswerQuestion>(_onAnswerQuestion);
    on<NextQuestion>(_onNextQuestion);
    on<PreviousQuestion>(_onPreviousQuestion);
    on<RestartQuiz>(_onRestartQuiz);
  }

  void _onStartQuiz(StartQuiz event, Emitter<QuizState> emit) {
    emit(QuizState(
      status: QuizStatus.inProgress,
      questions: event.questions,
      currentIndex: 0,
    ));
  }

  void _onAnswerQuestion(AnswerQuestion event, Emitter<QuizState> emit) {
    final question = state.currentQuestion;
    final isCorrect = _checkAnswer(question, event.answer);
    final newAnswers = Map<String, dynamic>.from(state.answers);
    final newResults = Map<String, bool>.from(state.results);

    newAnswers[question.id] = event.answer;
    newResults[question.id] = isCorrect;

    final newScore = newResults.values.where((r) => r).length;

    emit(state.copyWith(
      answers: newAnswers,
      results: newResults,
      score: newScore,
    ));
  }

  void _onNextQuestion(NextQuestion event, Emitter<QuizState> emit) {
    if (state.hasNext) {
      emit(state.copyWith(currentIndex: state.currentIndex + 1));
    } else {
      emit(state.copyWith(status: QuizStatus.finished));
    }
  }

  void _onPreviousQuestion(PreviousQuestion event, Emitter<QuizState> emit) {
    if (state.hasPrevious) {
      emit(state.copyWith(currentIndex: state.currentIndex - 1));
    }
  }

  void _onRestartQuiz(RestartQuiz event, Emitter<QuizState> emit) {
    emit(QuizState());
  }

  bool _checkAnswer(Question question, dynamic answer) {
    switch (question.type) {
      case QuizType.multipleChoice:
        final data = question.data as MultipleChoiceQuestionData;
        return answer == data.correctIndex;
      case QuizType.fillInBlank:
        final data = question.data as FillInBlankQuestionData;
        return (answer as String).trim().toLowerCase() ==
            data.correctAnswer.trim().toLowerCase();
      case QuizType.matching:
        final data = question.data as MatchingQuestionData;
        final userPairs = answer as Map<String, String>;
        for (final pair in data.pairs) {
          if (userPairs[pair.left] != pair.right) {
            return false;
          }
        }
        return true;
    }
  }
}