import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:fat_app/menu/menu_interpreter.dart';
import 'package:fat_app/menu/menu_models.dart';

/// Italian "Secondi" menu (user photo, Nov 30 2026): ALL-CAPS priced dish names,
/// each over a mixed-case English description. "POLLO PARMIGIANA 38" over the
/// short "Free range chicken parm" was split into two dishes, which shifted
/// every description after it. Same fixture (menu_secondi_ocr.json) as iOS.
void main() {
  test('each dish keeps its own description', () {
    final glossary = MenuGlossary.fromJson(
      jsonDecode(File('assets/data/menu_claim_glossary.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final f = jsonDecode(File('test/menu_secondi_ocr.json').readAsStringSync()) as Map<String, dynamic>;
    final page = MenuPage(0, [
      for (final l in (f['lines'] as List).cast<Map<String, dynamic>>())
        MenuOCRLine(
          l['text'] as String,
          Rect.fromLTWH((l['x'] as num).toDouble(), (l['y'] as num).toDouble(),
              (l['w'] as num).toDouble(), (l['h'] as num).toDouble()),
        ),
    ]);
    final r = MenuInterpreter(glossary).interpret([page]);
    expect(r.items.map((i) => '${i.dishName} | ${i.description}').toList(), [
      'POLLO AL LIMONE | Free range chicken breast in lemon sauce, mashed potatoes',
      'COTOLETTA DI POLLO | Free range chicken milanese, rughetta, tomato',
      'POLLO PARMIGIANA | Free range chicken parm',
      'SCALOPPINE AL MARSALA | Veal scaloppine, marsala wine, wild mushrooms, string beans',
      'SALTIMBOCCA ALLA ROMANA | Veal scaloppine, prosciutto, sage, white wine, mashed potaotes',
      'TAGLIATA AI FERRI | Grass fed Angus, grilled New York strip, tuscan fries, rughetta',
      'COSTATA DI VITELLO | VEAL CHOP. grass fed veal, choice of grilled or milanese',
      'SALMONE | Grilled atlantic salmon filet, sweet and sour red cabbage',
      'BRANZINO | Grilled mediterranean bass fillet, string beans, purple potatoes',
    ]);
  });
}
