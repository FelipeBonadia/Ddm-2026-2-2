import '../models/book.dart';
import '../models/reading_goals.dart';
import '../models/reading_note.dart';
import '../models/reading_session.dart';

/// Generic showcase data shown when browsing without an account (read-only)
/// and starter book templates offered on an empty authenticated homepage.
class DemoData {
  DemoData._();

  static bool _isPortuguese(String languageCode) =>
      languageCode.toLowerCase().startsWith('pt');

  static ReadingGoals goals() => const ReadingGoals(
    dailyPages: 25,
    dailyMinutes: 30,
    booksPerMonth: 2,
    booksPerYear: 18,
  );

  static List<Book> books(String languageCode) {
    final pt = _isPortuguese(languageCode);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);

    return [
      Book(
        id: 'demo-1984',
        title: '1984',
        author: 'George Orwell',
        edition: pt ? 'Edição Especial' : '75th Anniversary Edition',
        totalPages: 328,
        currentPage: 214,
        category: pt ? 'Ficção Distópica' : 'Dystopian Fiction',
        description: pt
            ? 'Um clássico atemporal sobre vigilância, linguagem e liberdade de pensamento em uma sociedade totalitária.'
            : 'A timeless classic about surveillance, language, and freedom of thought in a totalitarian society.',
        status: BookStatus.reading,
        rating: 5,
        startDate: today.subtract(const Duration(days: 12)),
        createdAt: today.subtract(const Duration(days: 12)),
        updatedAt: today,
      ),
      Book(
        id: 'demo-dom-casmurro',
        title: pt ? 'Dom Casmurro' : 'The Little Prince',
        author: pt ? 'Machado de Assis' : 'Antoine de Saint-Exupéry',
        edition: pt ? 'Edição Comentada' : 'Illustrated Edition',
        totalPages: pt ? 256 : 96,
        currentPage: pt ? 98 : 42,
        category: pt ? 'Clássicos' : 'Classics',
        description: pt
            ? 'Memórias de Bento Santiago entre a juventude, o ciúme e os silêncios de uma narrativa inesquecível.'
            : 'A poetic tale of friendship, curiosity, and looking closely at what truly matters.',
        status: BookStatus.reading,
        rating: 5,
        startDate: today.subtract(const Duration(days: 20)),
        createdAt: today.subtract(const Duration(days: 20)),
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      Book(
        id: 'demo-sapiens',
        title: pt
            ? 'Sapiens: Uma Breve História da Humanidade'
            : 'Sapiens: A Brief History of Humankind',
        author: 'Yuval Noah Harari',
        edition: pt ? '1ª edição' : '1st Edition',
        totalPages: 464,
        currentPage: 464,
        category: pt ? 'História' : 'History',
        description: pt
            ? 'Uma jornada pelas revoluções cognitiva, agrícola e científica que moldaram a espécie humana.'
            : 'A sweeping journey through the cognitive, agricultural, and scientific revolutions that shaped humanity.',
        status: BookStatus.completed,
        rating: 5,
        startDate: today.subtract(const Duration(days: 42)),
        completedAt: today.subtract(const Duration(days: 4)),
        createdAt: today.subtract(const Duration(days: 45)),
        updatedAt: today.subtract(const Duration(days: 4)),
      ),
      Book(
        id: 'demo-atomic-habits',
        title: pt ? 'Hábitos Atômicos' : 'Atomic Habits',
        author: 'James Clear',
        edition: pt ? 'Edição Revista' : 'Paperback Edition',
        totalPages: 320,
        currentPage: 320,
        category: pt ? 'Produtividade' : 'Self-Growth',
        description: pt
            ? 'Pequenas mudanças diárias e sistemas consistentes que geram resultados duradouros ao longo do tempo.'
            : 'Small daily improvements and consistent systems that compound into lasting results over time.',
        status: BookStatus.completed,
        rating: 4,
        startDate: today.subtract(const Duration(days: 78)),
        completedAt: today.subtract(const Duration(days: 48)),
        createdAt: today.subtract(const Duration(days: 80)),
        updatedAt: today.subtract(const Duration(days: 48)),
      ),
      Book(
        id: 'demo-dune',
        title: pt ? 'Duna' : 'Dune',
        author: 'Frank Herbert',
        edition: pt ? 'Edição de Colecionador' : 'Collector\'s Edition',
        totalPages: 680,
        currentPage: 190,
        category: pt ? 'Ficção Científica' : 'Science Fiction',
        description: pt
            ? 'Política, ecologia e destino se entrelaçam no planeta desértico de Arrakis.'
            : 'Politics, ecology, and destiny intertwine on the desert planet of Arrakis.',
        status: BookStatus.paused,
        rating: 4,
        startDate: today.subtract(const Duration(days: 60)),
        createdAt: today.subtract(const Duration(days: 65)),
        updatedAt: today.subtract(const Duration(days: 18)),
      ),
      Book(
        id: 'demo-meditations',
        title: pt ? 'Meditações' : 'Meditations',
        author: pt ? 'Marco Aurélio' : 'Marcus Aurelius',
        edition: pt ? 'Tradução Clássica' : 'Classic Translation',
        totalPages: 192,
        currentPage: 0,
        category: pt ? 'Filosofia' : 'Philosophy',
        description: pt
            ? 'Reflexões pessoais sobre serenidade, dever, disciplina e clareza mental.'
            : 'Personal reflections on serenity, duty, discipline, and clarity of mind.',
        status: BookStatus.wantToRead,
        createdAt: today.subtract(const Duration(days: 3)),
        updatedAt: today.subtract(const Duration(days: 3)),
      ),
      Book(
        id: 'demo-clean-code',
        title: pt ? 'Código Limpo' : 'Clean Code',
        author: 'Robert C. Martin',
        edition: pt ? '1ª edição' : '1st Edition',
        totalPages: 424,
        currentPage: 0,
        category: pt ? 'Tecnologia' : 'Technology',
        description: pt
            ? 'Boas práticas, legibilidade e cuidado artesanal na escrita de software sustentável.'
            : 'Practices, readability, and craftsmanship for writing maintainable software.',
        status: BookStatus.wantToRead,
        createdAt: today.subtract(const Duration(days: 7)),
        updatedAt: today.subtract(const Duration(days: 7)),
      ),
    ];
  }

  static List<ReadingSession> sessions(String languageCode) {
    final pt = _isPortuguese(languageCode);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 8, 30);

    DateTime monthsAgo(int months, int day) =>
        DateTime(now.year, now.month - months, day, 20);

    return [
      ReadingSession(
        id: 'demo-s1',
        bookId: 'demo-1984',
        startPage: 196,
        endPage: 214,
        durationMinutes: 24,
        completed: true,
        createdAt: today,
        notes: pt
            ? 'Capítulo sobre a novilíngua e controle de memória.'
            : 'Chapter on Newspeak and memory control.',
      ),
      ReadingSession(
        id: 'demo-s2',
        bookId: 'demo-dom-casmurro',
        startPage: 80,
        endPage: 98,
        durationMinutes: 28,
        completed: true,
        createdAt: today.subtract(const Duration(days: 1)),
        notes: pt
            ? 'Diálogos rápidos e cheios de ironia.'
            : 'Crisp chapter with memorable reflections.',
      ),
      ReadingSession(
        id: 'demo-s3',
        bookId: 'demo-1984',
        startPage: 168,
        endPage: 196,
        durationMinutes: 35,
        completed: true,
        createdAt: today.subtract(const Duration(days: 3)),
      ),
      ReadingSession(
        id: 'demo-s4',
        bookId: 'demo-sapiens',
        startPage: 420,
        endPage: 464,
        durationMinutes: 46,
        completed: true,
        createdAt: today.subtract(const Duration(days: 4)),
        notes: pt ? 'Conclusão do livro.' : 'Finished the final chapters.',
      ),
      ReadingSession(
        id: 'demo-s5',
        bookId: 'demo-sapiens',
        startPage: 340,
        endPage: 420,
        durationMinutes: 65,
        completed: true,
        createdAt: monthsAgo(1, 16),
      ),
      ReadingSession(
        id: 'demo-s6',
        bookId: 'demo-atomic-habits',
        startPage: 220,
        endPage: 320,
        durationMinutes: 72,
        completed: true,
        createdAt: monthsAgo(2, 14),
      ),
      ReadingSession(
        id: 'demo-s7',
        bookId: 'demo-dune',
        startPage: 110,
        endPage: 190,
        durationMinutes: 58,
        completed: true,
        createdAt: monthsAgo(3, 12),
      ),
      ReadingSession(
        id: 'demo-s8',
        bookId: 'demo-atomic-habits',
        startPage: 85,
        endPage: 170,
        durationMinutes: 60,
        completed: true,
        createdAt: monthsAgo(4, 10),
      ),
      ReadingSession(
        id: 'demo-s9',
        bookId: 'demo-atomic-habits',
        startPage: 1,
        endPage: 85,
        durationMinutes: 55,
        completed: true,
        createdAt: monthsAgo(5, 8),
      ),
    ];
  }

  static List<ReadingNote> notes(String languageCode) {
    final pt = _isPortuguese(languageCode);
    final now = DateTime.now();

    return [
      ReadingNote(
        id: 'demo-n1',
        bookId: 'demo-1984',
        content: pt
            ? '“Talvez não se quisesse tanto ser amado quanto ser compreendido.”'
            : '“Perhaps one did not want to be loved so much as to be understood.”',
        page: 210,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
        isFavorite: true,
      ),
      ReadingNote(
        id: 'demo-n2',
        bookId: 'demo-sapiens',
        content: pt
            ? 'Ficções compartilhadas permitem que milhões de desconhecidos cooperem em torno de regras e histórias em comum.'
            : 'Shared stories allow large groups of strangers to cooperate flexibly around common ideas.',
        page: 48,
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(days: 6)),
        isFavorite: true,
      ),
      ReadingNote(
        id: 'demo-n3',
        bookId: 'demo-atomic-habits',
        content: pt
            ? 'Você não sobe ao nível dos seus objetivos; você cai ao nível dos seus sistemas.'
            : 'You do not rise to the level of your goals. You fall to the level of your systems.',
        page: 27,
        createdAt: now.subtract(const Duration(days: 14)),
        updatedAt: now.subtract(const Duration(days: 14)),
        isFavorite: false,
      ),
    ];
  }

  /// Templates offered to newly signed-in users whose library is still empty.
  static List<Book> starterSuggestions(String languageCode) =>
      books(languageCode).take(4).toList();
}
