import '../l10n/gen/app_localizations.dart';

enum BookGenre {
  fiction,
  fantasy,
  scienceFiction,
  mystery,
  thriller,
  romance,
  horror,
  historicalFiction,
  dystopian,
  adventure,
  poetry,
  youngAdult,
  children,
  graphicNovels,
  nonfiction,
  biography,
  memoir,
  history,
  science,
  business,
  selfHelp,
  philosophy,
  other,
}

BookGenre? bookGenreFromValue(String? value) {
  final normalized = (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_-]+'), '');
  return switch (normalized) {
    'fiction' || 'ficção' || 'ficcion' => BookGenre.fiction,
    'fantasy' || 'fantasia' || 'fantasía' => BookGenre.fantasy,
    'sciencefiction' ||
    'ficçãocientífica' ||
    'ficcaocientifica' ||
    'cienciaficcion' => BookGenre.scienceFiction,
    'mystery' || 'mistério' || 'misterio' => BookGenre.mystery,
    'thriller' || 'suspense' => BookGenre.thriller,
    'romance' => BookGenre.romance,
    'horror' || 'terror' => BookGenre.horror,
    'historicalfiction' ||
    'ficçãohistórica' ||
    'ficcaohistorica' ||
    'ficcionhistorica' => BookGenre.historicalFiction,
    'dystopian' || 'dystopia' || 'distópico' || 'distopico' =>
      BookGenre.dystopian,
    'adventure' || 'aventura' => BookGenre.adventure,
    'poetry' || 'poesia' || 'poesía' => BookGenre.poetry,
    'youngadult' || 'ya' || 'juvenil' => BookGenre.youngAdult,
    'children' || 'childrensbooks' || 'infantil' => BookGenre.children,
    'graphicnovels' || 'graphicnovel' || 'comic' || 'comics' || 'manga' =>
      BookGenre.graphicNovels,
    'nonfiction' || 'nãoficção' || 'naoficcao' || 'noficción' || 'noficcion' =>
      BookGenre.nonfiction,
    'biography' || 'biografia' || 'biografía' => BookGenre.biography,
    'memoir' || 'memórias' || 'memorias' || 'autobiography' =>
      BookGenre.memoir,
    'history' || 'história' || 'historia' => BookGenre.history,
    'science' || 'ciência' || 'ciencia' => BookGenre.science,
    'business' || 'negócios' || 'negocios' => BookGenre.business,
    'selfhelp' ||
    'personaldevelopment' ||
    'selfgrowth' ||
    'autoajuda' ||
    'desenvolvimentopessoal' ||
    'produtividade' => BookGenre.selfHelp,
    'philosophy' || 'filosofia' => BookGenre.philosophy,
    'other' || 'outro' || 'outra' || 'otros' || 'andere' => BookGenre.other,
    _ => null,
  };
}

String bookGenreLabel(AppLocalizations l, String? value) {
  final genre = bookGenreFromValue(value);
  if (genre == null) return value?.trim() ?? '';
  return switch (genre) {
    BookGenre.fiction => l.genreFiction,
    BookGenre.fantasy => l.genreFantasy,
    BookGenre.scienceFiction => l.genreScienceFiction,
    BookGenre.mystery => l.genreMystery,
    BookGenre.thriller => l.genreThriller,
    BookGenre.romance => l.genreRomance,
    BookGenre.horror => l.genreHorror,
    BookGenre.historicalFiction => l.genreHistoricalFiction,
    BookGenre.dystopian => l.genreDystopian,
    BookGenre.adventure => l.genreAdventure,
    BookGenre.poetry => l.genrePoetry,
    BookGenre.youngAdult => l.genreYoungAdult,
    BookGenre.children => l.genreChildren,
    BookGenre.graphicNovels => l.genreGraphicNovels,
    BookGenre.nonfiction => l.genreNonfiction,
    BookGenre.biography => l.genreBiography,
    BookGenre.memoir => l.genreMemoir,
    BookGenre.history => l.genreHistory,
    BookGenre.science => l.genreScience,
    BookGenre.business => l.genreBusiness,
    BookGenre.selfHelp => l.genreSelfHelp,
    BookGenre.philosophy => l.genrePhilosophy,
    BookGenre.other => l.genreOther,
  };
}
