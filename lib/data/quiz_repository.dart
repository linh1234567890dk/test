import '../models/quiz_type.dart';
import '../models/question.dart';

class QuizRepository {
  List<Question> getQuestions() {
    return [
      // Multiple Choice
      Question(
        id: 'mc1',
        type: QuizType.multipleChoice,
        data: MultipleChoiceQuestionData(
          question: 'Flutter được phát triển bởi công ty nào?',
          options: ['Apple', 'Google', 'Facebook', 'Microsoft'],
          correctIndex: 1,
        ),
      ),
      Question(
        id: 'mc2',
        type: QuizType.multipleChoice,
        data: MultipleChoiceQuestionData(
          question: 'Ngôn ngữ lập trình chính của Flutter là gì?',
          options: ['Java', 'Kotlin', 'Dart', 'Swift'],
          correctIndex: 2,
        ),
      ),
      Question(
        id: 'mc3',
        type: QuizType.multipleChoice,
        data: MultipleChoiceQuestionData(
          question: 'Widget nào dùng để hiển thị văn bản trong Flutter?',
          options: ['Container', 'Column', 'Text', 'Row'],
          correctIndex: 2,
        ),
      ),

      // Fill in Blank
      Question(
        id: 'fb1',
        type: QuizType.fillInBlank,
        data: FillInBlankQuestionData(
          question: 'Flutter sử dụng engine đồ họa _____ để render UI.',
          correctAnswer: 'Skia',
        ),
      ),
      Question(
        id: 'fb2',
        type: QuizType.fillInBlank,
        data: FillInBlankQuestionData(
          question: 'Để quản lý state trong Flutter, ta có thể dùng thư viện _____ .',
          correctAnswer: 'flutter_bloc',
        ),
      ),
      Question(
        id: 'fb3',
        type: QuizType.fillInBlank,
        data: FillInBlankQuestionData(
          question: 'Hot _____ là tính năng giúp cập nhật code nhanh trong Flutter mà không mất state.',
          correctAnswer: 'reload',
        ),
      ),

      // Matching
      Question(
        id: 'mat1',
        type: QuizType.matching,
        data: MatchingQuestionData(
          question: 'Nối tên widget với chức năng tương ứng:',
          pairs: [
            MatchingPair(left: 'Container', right: 'Widget chứa và trang trí'),
            MatchingPair(left: 'Column', right: 'Sắp xếp con theo chiều dọc'),
            MatchingPair(left: 'Row', right: 'Sắp xếp con theo chiều ngang'),
            MatchingPair(left: 'Stack', right: 'Xếp chồng các widget lên nhau'),
          ],
        ),
      ),
      Question(
        id: 'mat2',
        type: QuizType.matching,
        data: MatchingQuestionData(
          question: 'Nối khái niệm Flutter với định nghĩa:',
          pairs: [
            MatchingPair(left: 'StatefulWidget', right: 'Widget có thể thay đổi state'),
            MatchingPair(left: 'StatelessWidget', right: 'Widget không thay đổi'),
            MatchingPair(left: 'BuildContext', right: 'Vị trí của widget trong widget tree'),
            MatchingPair(left: 'InheritedWidget', right: 'Truyền dữ liệu xuống widget con'),
          ],
        ),
      ),
    ];
  }
}