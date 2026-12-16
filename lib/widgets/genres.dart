import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';

/// Os climas/gêneros para explorar no Spotify: (nome, busca, bichinho, cor).
const spotifyGenres = [
  ('Lo-fi fofinho', 'lofi cute', CritterKind.bunny, 0),
  ('J-pop', 'j-pop hits', CritterKind.cat, 1),
  ('K-pop', 'k-pop hits', CritterKind.bear, 2),
  ('Anime', 'anime opening songs', CritterKind.panda, 3),
  ('City pop', 'japanese city pop', CritterKind.chick, 0),
  ('Pop BR', 'pop brasileiro hits', CritterKind.cat, 2),
  ('Vocaloid', 'vocaloid hits', CritterKind.unicorn, 1),
  ('Indie', 'indie pop', CritterKind.owl, 3),
  ('Rock', 'rock hits', CritterKind.bat, 0),
  ('MPB', 'mpb classicos', CritterKind.frog, 2),
  ('Games', 'video game music', CritterKind.dragon, 1),
  ('Para estudar', 'study lofi piano', CritterKind.hoodBunny, 3),
];

/// Quantas colunas cabem em [width] com cartões de pelo menos [min] de
/// largura, sempre fechando as fileiras (12 = 6+6, 4+4+4, 3+3+3+3…).
int genreColumns(double width, {double min = 110, double gap = 14}) {
  for (final cols in const [12, 6, 4, 3, 2]) {
    if ((width - (cols - 1) * gap) / cols >= min) return cols;
  }
  return 1;
}

/// Grade de gêneros que ocupa a largura toda (a Busca vazia).
class GenreGrid extends StatelessWidget {
  const GenreGrid({super.key, required this.onTap});
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 10.0;
        final cols = genreColumns(c.maxWidth, min: 150, gap: gap);
        final w = ((c.maxWidth - (cols - 1) * gap) / cols).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, query, kind, color) in spotifyGenres)
              SizedBox(
                width: w,
                height: 74,
                child: Material(
                  color: p.cover(color),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: p.ink, width: 2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onTap(query),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.tr(label),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(15.5, weight: 800, color: p.text),
                            ),
                          ),
                          Critter(kind, size: 46),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
