import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/camera_error.dart';
import '../cuts/cut_guide.dart';
import '../cuts/cut_screens.dart';
import '../services/lost_photo_recovery.dart';
import '../services/scan_store.dart';
import '../theme/fat_theme.dart';
import 'menu_explainer.dart';
import 'menu_interpreter.dart';
import 'menu_models.dart';
import 'menu_ocr.dart';
import 'menu_share.dart';

const _usStates = [
  'AL','AK','AZ','AR','CA','CO','CT','DE','DC','FL','GA','HI','ID','IL','IN','IA','KS','KY',
  'LA','ME','MD','MA','MI','MN','MS','MO','MT','NE','NV','NH','NJ','NM','NY','NC','ND','OH',
  'OK','OR','PA','RI','SC','SD','TN','TX','UT','VT','VA','WA','WV','WI','WY',
];

const _menuBlue = FATTheme.navy;
const _certBlue = FATTheme.navy;
const _certPaleBlue = FATTheme.paleBlue;

// ── Capture ─────────────────────────────────────────────────────────────────

/// Entry screen for the menu track: photograph one or more menu pages (or
/// import a screenshot of a QR-code menu), read them, and open Dishes found.
class MenuScanScreen extends StatefulWidget {
  // Menu pages recovered after Android restarted the app mid-capture
  // (LostPhotoRecovery); shown in the page strip, ready for Read Menu.
  final List<String> recoveredPhotoPaths;

  const MenuScanScreen({super.key, this.recoveredPhotoPaths = const []});

  @override
  State<MenuScanScreen> createState() => _MenuScanScreenState();
}

class _MenuScanScreenState extends State<MenuScanScreen> {
  final List<String> _pages = [];
  bool _reading = false;
  String? _error;
  String _state = '';

  @override
  void initState() {
    super.initState();
    _pages.addAll(widget.recoveredPhotoPaths);
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _state = p.getString('menuDiningState') ?? '');
    });
  }

  Future<void> _setState(String s) async {
    setState(() => _state = s);
    (await SharedPreferences.getInstance()).setString('menuDiningState', s);
  }

  Future<void> _add(ImageSource source) async {
    try {
      final picker = ImagePicker();
      if (source == ImageSource.gallery) {
        final files = await picker.pickMultiImage(imageQuality: 90, limit: 6);
        if (files.isEmpty) return;
        setState(() {
          _error = null;
          _pages.addAll(files.map((f) => f.path));
        });
      } else {
        final f = await LostPhotoRecovery.pickImage(PhotoScan.menu, source: source);
        if (f == null || !mounted) return;
        setState(() {
          _error = null;
          _pages.add(f.path);
        });
      }
    } catch (e) {
      setState(() => _error = CameraError.message(e,
          otherwise: 'Couldn’t open the photo: $e'));
    }
  }

  Future<void> _read() async {
    setState(() {
      _reading = true;
      _error = null;
    });
    final ocr = <MenuPage>[];
    for (var i = 0; i < _pages.length; i++) {
      try {
        ocr.add(await MenuOCR.recognize(_pages[i], i));
      } catch (_) {/* skip unreadable page */}
    }
    if (!mounted) return;
    if (ocr.isEmpty) {
      setState(() {
        _reading = false;
        _error = 'Couldn’t read any text. Try a closer, flatter photo with less glare.';
      });
      return;
    }
    final glossary = await MenuClaimExplainer.loadGlossary();
    final result = MenuInterpreter(glossary)
        .interpret(ocr, diningState: _state.isEmpty ? null : _state);
    if (!mounted) return;
    setState(() => _reading = false);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => MenuDishesScreen(result: result, glossary: glossary, imagePaths: List.of(_pages)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Photograph the dishes you’re choosing between. FAT explains the '
              'sourcing words on the menu and gives you questions to ask your server or chef.',
              style: TextStyle(fontSize: 16, height: 1.3)),
          const SizedBox(height: 10),
          const Text('FAT explains menu words. It doesn’t grade restaurants — the '
              'kitchen’s answers are the disclosure.',
              style: TextStyle(fontSize: 14, color: FATTheme.textSecondary)),
          const SizedBox(height: 12),
          const Align(alignment: Alignment.centerLeft, child: MenuReadTipsPill()),
          const SizedBox(height: 14),
          _bigButton(
            icon: Icons.photo_camera,
            label: _pages.isEmpty ? 'Photograph Menu' : 'Add Another Page',
            isNextStep: _pages.isEmpty,
            onTap: () => _add(ImageSource.camera),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _add(ImageSource.gallery),
            icon: const Icon(Icons.photo_library, color: FATTheme.actionBlue),
            label: const Text('Import a Screenshot (QR-code menus)',
                style: TextStyle(color: FATTheme.actionBlue, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              side: const BorderSide(color: FATTheme.actionBlue, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
            ),
          ),
          if (_pages.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(children: [
              Text(_pages.length == 1 ? '1 page' : '${_pages.length} pages',
                  style: const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 18, fontWeight: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() {
                  _pages.clear();
                  _error = null;
                }),
                child: const Text('Clear', style: TextStyle(color: FATTheme.errorRed)),
              ),
            ]),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _pages.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (_, i) => Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(File(_pages[i]), width: 90, height: 120, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () => setState(() => _pages.removeAt(i)),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.cancel, color: Colors.white, shadows: [Shadow(blurRadius: 3)]),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: FATTheme.errorBGTint, borderRadius: BorderRadius.circular(10)),
              child: Text(_error!,
                  style: const TextStyle(
                      color: FATTheme.errorRed, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ],
          if (_pages.isNotEmpty) ...[
            const SizedBox(height: 18),
            _bigButton(
              icon: null,
              label: _reading ? 'Reading menu…' : 'Read Menu',
              isNextStep: true,
              onTap: _reading ? null : _read,
              busy: _reading,
            ),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: FATTheme.box,
            child: Row(children: [
              const Text('Dining in',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const Spacer(),
              DropdownButton<String>(
                value: _state,
                underline: const SizedBox.shrink(),
                style: const TextStyle(color: FATTheme.actionBlue, fontSize: 16),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Not set')),
                  for (final s in _usStates) DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => _setState(v ?? ''),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const MenuLearnScreen())),
            child: const Row(children: [
              Icon(Icons.menu_book, color: FATTheme.actionBlue, size: 16),
              SizedBox(width: 6),
              Text('What a menu can and can’t tell you',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: FATTheme.actionBlue,
                      decoration: TextDecoration.underline)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _bigButton({
    required IconData? icon,
    required String label,
    required bool isNextStep,
    required VoidCallback? onTap,
    bool busy = false,
  }) {
    // Amber marks the next step: photograph, then read.
    final fill = isNextStep ? FATTheme.gold : FATTheme.actionBlue;
    final ink = isNextStep ? FATTheme.navy : Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (busy)
            SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: ink))
          else if (icon != null)
            Icon(icon, color: ink),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  color: ink, fontSize: 20, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }
}

// ── Dishes found ────────────────────────────────────────────────────────────

class MenuDishesScreen extends StatefulWidget {
  final MenuResult result;
  final MenuGlossary glossary;

  /// The menu page photos, for Save, Share and the question email.
  final List<String> imagePaths;

  /// Set when the result is already in History (opened from History).
  final String? savedId;
  const MenuDishesScreen(
      {super.key, required this.result, required this.glossary, this.imagePaths = const [], this.savedId});

  @override
  State<MenuDishesScreen> createState() => _MenuDishesScreenState();
}

class _MenuDishesScreenState extends State<MenuDishesScreen> {
  MenuResult get r => widget.result;
  late String? _savedId = widget.savedId;
  bool _saving = false;

  void _changed() {
    final id = _savedId;
    if (id != null) ScanStore.instance.updateMenu(id, r);
  }

  Future<void> _save() async {
    if (_saving || _savedId != null) return;
    setState(() => _saving = true);
    final rec = await ScanStore.instance.saveMenu(r, widget.imagePaths);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _savedId = rec.id;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to History · Menus.')));
  }

  List<XFile> get _photoFiles =>
      [for (final p in widget.imagePaths.take(4)) if (File(p).existsSync()) XFile(p)];

  /// Share sheet: the menu photos plus the full write-up (dishes, sourcing
  /// words, questions). Text is the reliable payload whatever the target does.
  Future<void> _share() async {
    final text = MenuShare.text(r, widget.glossary);
    final files = _photoFiles;
    if (files.isEmpty) {
      await Share.share(text, subject: 'FAT App — restaurant menu');
    } else {
      await Share.shareXFiles(files, text: text, subject: 'FAT App — restaurant menu');
    }
  }

  Future<void> _questions() async {
    final text = 'I have a question about this FAT App menu read:\n\n'
        '[Please describe your question here]\n\n'
        'Please email FAT at dirkadams@farmanimaltransparency.com\n\n'
        '---\n${MenuShare.text(r, widget.glossary)}';
    final files = _photoFiles;
    if (files.isEmpty) {
      await Share.share(text, subject: 'Question about a FAT App menu read');
    } else {
      await Share.shareXFiles(files, text: text, subject: 'Question about a FAT App menu read');
    }
  }

  Widget _actions() {
    Widget green(String label, VoidCallback? onTap) => Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: Opacity(
              opacity: onTap == null ? 0.6 : 1,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: FATTheme.actionBlue, borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
                child: Text(label,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ),
        );
    return Column(children: [
      Row(children: [
        green(_savedId != null ? 'Saved' : (_saving ? 'Saving…' : 'Save'),
            (_savedId != null || _saving) ? null : _save),
        const SizedBox(width: 14),
        green('Share', _share),
      ]),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: _questions,
        child: Container(
          width: double.infinity,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: FATTheme.warning, borderRadius: BorderRadius.circular(10)),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.help_outline, color: Colors.white),
            SizedBox(width: 8),
            Text('Questions?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          ]),
        ),
      ),
    ]);
  }

  Future<void> _fixProtein(MenuItem item) async {
    final chosen = await showModalBottomSheet<List<ProteinFamily>>(
      context: context,
      showDragHandle: true,
      builder: (_) => _ProteinEditor(item: item),
    );
    if (chosen == null) return;
    setState(() {
      item.proteins = chosen;
      MenuInterpreter(widget.glossary).reinterpret(item, r);
    });
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final items = r.visibleItems;
    final withClaims = items.where((i) => MenuClaimExplainer.hasSourcingClaim(i, widget.glossary)).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Dishes found')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          if (widget.imagePaths.isNotEmpty) ...[
            Text(widget.imagePaths.length == 1 ? 'Your menu photo' : 'Your menu photos',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: FATTheme.textSecondary)),
            const SizedBox(height: 6),
            MenuPhotoStrip(paths: widget.imagePaths),
            const SizedBox(height: 4),
            const Text('Tap to see the whole page and zoom in.',
                style: TextStyle(fontSize: 12, color: FATTheme.textSecondary)),
            const SizedBox(height: 14),
          ],
          Text(
            '${items.length} ${items.length == 1 ? 'dish' : 'dishes'} with meat or seafood · '
            '$withClaims with a sourcing claim',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
              'Tap a dish to see what its sourcing words mean and what to ask. '
              'Swipe to remove anything that isn’t a dish; long-press to fix the protein.',
              style: TextStyle(fontSize: 13, color: FATTheme.textSecondary)),
          if (r.layoutUncertain) ...[
            const SizedBox(height: 10),
            const Row(children: [
              Icon(Icons.warning_amber, color: FATTheme.warning, size: 18),
              SizedBox(width: 6),
              Expanded(
                  child: Text('Layout uncertain — columns may have run together. Check dish names below.',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: FATTheme.warning))),
            ]),
          ],
          if (r.headerStatements.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('From the menu’s header',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: FATTheme.textSecondary)),
            for (final s in r.headerStatements)
              Text('“$s”', style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Text(
                'No meat, poultry or seafood dishes found. Try a closer photo of the section you’re ordering from.',
                style: TextStyle(fontSize: 14, color: FATTheme.textSecondary)),
          for (final item in items)
            Dismissible(
              key: ValueKey(item.id),
              direction: DismissDirection.endToStart,
              background: Container(
                color: FATTheme.errorRed,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Text('Not a dish',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ),
              onDismissed: (_) {
                setState(() => item.dismissed = true);
                _changed();
              },
              child: InkWell(
                onLongPress: () => _fixProtein(item),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MenuDishScreen(
                      item: item, glossary: widget.glossary, diningState: r.diningState),
                )),
                child: _DishRow(
                  item: item,
                  onAsk: () => showMenuAskSheet(context,
                      item: item, glossary: widget.glossary, diningState: r.diningState),
                ),
              ),
            ),
          const SizedBox(height: 20),
          _actions(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _DishRow extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onAsk;
  const _DishRow({required this.item, required this.onAsk});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
          color: Colors.white, border: Border(bottom: BorderSide(color: FATTheme.hairline))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.dishName,
                maxLines: 2,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            if (item.description.isNotEmpty)
              Text(item.description,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 13, color: FATTheme.textSecondary)),
            if (item.addOns.isNotEmpty)
              Text('Optional add-on: ${item.addOns.join('; ')}',
                  maxLines: 2,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500, color: FATTheme.textSecondary)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final p in item.proteins)
                item.addOnProteins.contains(p)
                    ? _Chip('${p.displayName} · add-on', _ChipStyle.addOn)
                    : _Chip(p.displayName, _ChipStyle.protein),
              if (item.proteins.isEmpty) const _Chip('protein unknown', _ChipStyle.muted),
              if (item.minorProteinOnly) const _Chip('minor ingredient', _ChipStyle.muted),
              for (final t in MenuClaimExplainer.tags(item).where((t) => !t.isNote))
                _Chip(t.text, t.inheritedFromHeader ? _ChipStyle.inherited : _ChipStyle.claim),
              if (!MenuClaimExplainer.hasSourcingClaim(item)) const _Chip('no sourcing claim', _ChipStyle.muted),
              // "about tuna": FAT can explain the species, but the menu claims nothing.
              for (final t in MenuClaimExplainer.tags(item).where((t) => t.isNote))
                _Chip('about ${t.text}', _ChipStyle.note),
            ]),
            const SizedBox(height: 6),
            // Its own tap target: the button handles the tap, so the row's
            // InkWell never navigates.
            OutlinedButton.icon(
              key: ValueKey('menu-ask-${item.id}'),
              onPressed: onAsk,
              icon: const Icon(Icons.chat_bubble_outline, size: 16, color: FATTheme.actionBlue),
              label: const Text(MenuAskCopy.rowButton,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                side: const BorderSide(color: FATTheme.actionBlue),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
              ),
            ),
          ]),
        ),
        const Icon(Icons.chevron_right, color: FATTheme.textSecondary),
      ]),
    );
  }
}

enum _ChipStyle { protein, addOn, claim, inherited, muted, note }

class _Chip extends StatelessWidget {
  final String text;
  final _ChipStyle style;
  const _Chip(this.text, this.style);

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (style) {
      _ChipStyle.protein => (Colors.white, FATTheme.actionBlue),
      _ChipStyle.addOn => (FATTheme.actionBlue, Colors.transparent),
      _ChipStyle.claim => (_certBlue, _certPaleBlue),
      _ChipStyle.inherited => (_certBlue, _certPaleBlue.withValues(alpha: 0.5)),
      _ChipStyle.muted => (FATTheme.textSecondary, FATTheme.hairline),
      _ChipStyle.note => (FATTheme.textSecondary, Colors.transparent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: style == _ChipStyle.addOn
              ? Border.all(color: FATTheme.actionBlue, width: 1.5)
              : style == _ChipStyle.note
                  ? Border.all(color: FATTheme.accentLine)
                  : null),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _ProteinEditor extends StatefulWidget {
  final MenuItem item;
  const _ProteinEditor({required this.item});

  @override
  State<_ProteinEditor> createState() => _ProteinEditorState();
}

class _ProteinEditorState extends State<_ProteinEditor> {
  late final Set<ProteinFamily> _sel = widget.item.proteins.toSet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.item.dishName,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('What’s in this dish?', style: TextStyle(color: FATTheme.textSecondary)),
          for (final p in ProteinFamily.values)
            SwitchListTile(
              dense: true,
              activeThumbColor: FATTheme.actionBlue,
              title: Text(p.displayName),
              value: _sel.contains(p),
              onChanged: (on) => setState(() => on ? _sel.add(p) : _sel.remove(p)),
            ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FATTheme.actionBlue),
            onPressed: () => Navigator.pop(
                context, ProteinFamily.values.where(_sel.contains).toList()),
            child: const Text('Save'),
          ),
        ]),
      ),
    );
  }
}

// ── Dish detail: claim cards ────────────────────────────────────────────────

class MenuDishScreen extends StatelessWidget {
  final MenuItem item;
  final MenuGlossary glossary;
  final String? diningState;
  const MenuDishScreen({super.key, required this.item, required this.glossary, required this.diningState});

  @override
  Widget build(BuildContext context) {
    final cards = MenuClaimExplainer.cards(item, glossary, diningState);
    return Scaffold(
      appBar: AppBar(title: const Text('Dish')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(item.dishName, style: const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 26, fontWeight: FontWeight.w700)),
          if (item.description.isNotEmpty)
            Text(item.description,
                style: const TextStyle(fontSize: 15, color: FATTheme.textSecondary)),
          if (item.addOns.isNotEmpty)
            Text(
                'Optional add-on: ${item.addOns.join('; ')}'
                '${item.addOnProteins.isEmpty ? '' : ' (${item.addOnProteins.map((p) => p.displayName).join(', ')})'}',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w500, color: FATTheme.textSecondary)),
          if (item.section != null)
            Text(item.section!.toUpperCase(),
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w800, color: FATTheme.textSecondary)),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => showMenuAskSheet(context,
                item: item, glossary: glossary, diningState: diningState, showMore: false),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: FATTheme.gold, borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.forum, color: FATTheme.navy),
                SizedBox(width: 10),
                Text('Questions for the table',
                    style: TextStyle(color: FATTheme.navy, fontSize: 18, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          for (final c in cards) _ClaimCardView(card: c),
          _DishCutLink(item: item),
          _DishLearnMore(item: item),
          const SizedBox(height: 12),
          const Center(
            child: Text(MenuAskCopy.closingThought,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: FATTheme.textSecondary)),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// "About the cut" link when a dish names a cut ("Dry Aged Ribeye").
class _DishCutLink extends StatelessWidget {
  final MenuItem item;
  const _DishCutLink({required this.item});

  /// Beef and pork by protein; chicken only when the dish says chicken, so a
  /// duck breast isn't read as one. Mirrors iOS MenuDishDetailView.cutSpecies.
  static Set<String> cutSpecies(MenuItem item) => {
        if (item.proteins.contains(ProteinFamily.beef)) 'beef',
        if (item.proteins.contains(ProteinFamily.pork)) 'pork',
        if (item.proteins.contains(ProteinFamily.poultry) &&
            RegExp(r'\b(chicken|poussin|cornish)\b', caseSensitive: false).hasMatch(item.fullText))
          'chicken',
      };

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CutGuide>(
      future: CutGuide.load(),
      builder: (context, snap) {
        final g = snap.data;
        final cut = g?.cutInDish(item.fullText, cutSpecies(item));
        if (g == null || cut == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => CutDetailScreen(cut: cut, guide: g))),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                  border: Border.all(color: Colors.black12)),
              child: Row(children: [
                SizedBox(width: 84, height: 48, child: Image.asset(cut.asset, fit: BoxFit.contain)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('ABOUT THE CUT',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: FATTheme.actionBlue)),
                    Text(cut.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const Text('Where it comes from on the animal',
                        style: TextStyle(fontSize: 13, color: FATTheme.textSecondary)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: Colors.black38),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _ClaimCardView extends StatelessWidget {
  final MenuClaimCard card;
  const _ClaimCardView({required this.card});

  Widget _part(String heading, String body) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w900, color: FATTheme.textSecondary)),
          const SizedBox(height: 4),
          Text(body,
              style: const TextStyle(fontSize: 15, height: 1.3, color: FATTheme.textSecondary)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        border: Border.all(color: FATTheme.accentLine),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Text(card.title,
                  style: const TextStyle(
                      fontFamily: FATTheme.headingFont, fontSize: 20, fontWeight: FontWeight.w700, color: _certBlue))),
          if (card.entry != null)
            Text(card.entry!.family.displayName,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w800, color: FATTheme.textSecondary)),
        ]),
        if (card.inheritedFromHeader) ...[
          const SizedBox(height: 4),
          const Text('From the menu’s header',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
        ],
        const SizedBox(height: 12),
        _part('What it means', card.meaning),
        const SizedBox(height: 4),
        Text(card.authority ?? 'No legal definition',
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: FATTheme.textSecondary)),
        const SizedBox(height: 12),
        _part('What it doesn’t tell you', card.gap),
        if (card.sourceNote != null) ...[
          const SizedBox(height: 12),
          _part('On file', card.sourceNote!),
        ],
        if (card.stateNote != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: const Color(0xFFFEF5E7), borderRadius: BorderRadius.circular(8)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.place, size: 16, color: _menuBlue),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(card.stateNote!,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: _menuBlue))),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        const Text('Ask',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: FATTheme.actionBlue)),
        for (final q in card.questions)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.help, size: 18, color: FATTheme.actionBlue),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(q,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            ]),
          ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const MenuLearnScreen())),
          child: const Text('What a menu can and can’t tell you',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: FATTheme.actionBlue,
                  decoration: TextDecoration.underline)),
        ),
      ]),
    );
  }
}

// ── Ask about this dish ─────────────────────────────────────────────────────

/// Opens the compact "Ask about this dish" sheet: the dish's two questions,
/// worth asking the server out loud, with a courtesy tip, Copy and More about
/// this dish. Used by the dish-row button and the detail screen's "Questions
/// for the table".
Future<void> showMenuAskSheet(
  BuildContext context, {
  required MenuItem item,
  required MenuGlossary glossary,
  required String? diningState,
  bool showMore = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final questions = MenuClaimExplainer.askQuestions(item, glossary);
      return MenuAskSheet(
        item: item,
        questions: questions,
        extraQuestions: MenuClaimExplainer.shopKindQuestions(item, glossary, questions),
        onMore: showMore
            ? () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      MenuDishScreen(item: item, glossary: glossary, diningState: diningState),
                ));
              }
            : null,
      );
    },
  );
}

class MenuAskSheet extends StatefulWidget {
  final MenuItem item;
  final List<String> questions;

  /// "More questions you could ask" (ASPCA ShopKind); empty for seafood.
  final List<String> extraQuestions;

  /// "More about this dish"; null on the detail screen itself.
  final VoidCallback? onMore;
  const MenuAskSheet(
      {super.key,
      required this.item,
      required this.questions,
      this.extraQuestions = const [],
      this.onMore});

  @override
  State<MenuAskSheet> createState() => _MenuAskSheetState();
}

class _MenuAskSheetState extends State<MenuAskSheet> {
  bool _copied = false;
  bool _showMore = false;

  /// Collapsed by default; the ShopKind questions, a note and the guide link.
  Widget _moreQuestions() {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const ValueKey('menuMoreQuestions'),
        initiallyExpanded: false,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 4),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: FATTheme.actionBlue,
        collapsedIconColor: FATTheme.actionBlue,
        onExpansionChanged: (open) => setState(() => _showMore = open),
        title: const Text(MenuAskCopy.moreTitle,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        subtitle: const Text(MenuAskCopy.moreSubtitle,
            style: TextStyle(fontSize: 13, color: FATTheme.textSecondary)),
        children: [
          for (final q in widget.extraQuestions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(
                  width: 24,
                  child: Text('•',
                      style: TextStyle(
                          fontFamily: FATTheme.headingFont, fontSize: 16, fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
                ),
                Expanded(
                    child: Text(q,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.25))),
              ]),
            ),
          const Text(MenuAskCopy.shopKindNote,
              style: TextStyle(fontSize: 13, height: 1.3, color: FATTheme.textSecondary)),
          TextButton.icon(
            key: const ValueKey('menuShopKindLink'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => launchUrl(Uri.parse(MenuAskCopy.shopKindURL),
                mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new, size: 16, color: FATTheme.actionBlue),
            label: const Text(MenuAskCopy.shopKindLink,
                style: TextStyle(fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
          ),
        ],
      ),
    );
  }


  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(
        text: MenuClaimExplainer.shareText(widget.item, widget.questions,
            extra: _showMore ? widget.extraQuestions : const [])));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.item.dishName,
              style: const TextStyle(fontFamily: FATTheme.headingFont, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          const Text(MenuAskCopy.sheetTitle,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: FATTheme.textSecondary)),
          const SizedBox(height: 12),
          for (var i = 0; i < qs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 24,
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          fontFamily: FATTheme.headingFont, fontSize: 17, fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
                ),
                Expanded(
                    child: Text(qs[i],
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.25))),
              ]),
            ),
          const SizedBox(height: 2),
          const _SheetTip(icon: Icons.waving_hand_outlined, text: MenuAskCopy.closeWith),
          const _SheetTip(icon: Icons.restaurant, text: MenuAskCopy.kitchenNote),
          if (widget.extraQuestions.isNotEmpty) _moreQuestions(),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  side: const BorderSide(color: FATTheme.actionBlue)),
              onPressed: _copy,
              icon: const Icon(Icons.copy, color: FATTheme.actionBlue),
              label: const Text(MenuAskCopy.copy,
                  style: TextStyle(color: FATTheme.actionBlue, fontWeight: FontWeight.w800)),
            ),
          ),
          AnimatedOpacity(
            opacity: _copied ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Row(children: [
                Icon(Icons.check_circle, size: 16, color: FATTheme.actionBlue),
                SizedBox(width: 6),
                Text(MenuAskCopy.copied,
                    style: TextStyle(fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
              ]),
            ),
          ),
          if (widget.onMore != null)
            Center(
              child: TextButton(
                onPressed: widget.onMore,
                child: const Text(MenuAskCopy.moreAboutDish,
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// One courtesy line under the questions in the ask sheet.
class _SheetTip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SheetTip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: FATTheme.textSecondary),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 14, height: 1.3, color: FATTheme.textSecondary))),
      ]),
    );
  }
}

/// "Learn more": consumer reading for this dish (MenuLearnLinks).
class _DishLearnMore extends StatelessWidget {
  final MenuItem item;
  const _DishLearnMore({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(FATTheme.cornerRadius)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(MenuAskCopy.learnMore,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _menuBlue)),
        for (final link in MenuLearnLinks.linksFor(item))
          InkWell(
            onTap: () => launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication),
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(link.title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: FATTheme.actionBlue)),
                    if (link.blurb != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(link.blurb!,
                            style: const TextStyle(fontSize: 13, height: 1.3, color: FATTheme.textSecondary)),
                      ),
                  ]),
                ),
                const Icon(Icons.open_in_new, size: 18, color: FATTheme.actionBlue),
              ]),
            ),
          ),
      ]),
    );
  }
}

// ── Learn article ───────────────────────────────────────────────────────────

class MenuLearnScreen extends StatelessWidget {
  const MenuLearnScreen({super.key});

  static const _sections = <(String, String)>[
    ('Why FAT explains menu words',
        'Menu words are rarely explained. Country-of-origin rules don’t apply to restaurants. The USDA’s rules for claims like “grass-fed” or “raised without antibiotics” cover packaged meat in stores, not menu copy. And words like “local,” “Wagyu” and “heritage” have no federal definition at all. Nobody explains them at the table, so FAT does.'),
    ('So the question is the tool',
        'If you know that “grass-fed” doesn’t say whether the animal was finished on grain, or that “Gulf shrimp” names a body of water rather than a country, you can ask a better question. The kitchen’s answer is the disclosure. FAT supplies the words and the questions; the restaurant supplies the facts.'),
    ('What a menu usually leaves out',
        'Species (which snapper?), origin (which country?), method (wild or farmed, and how caught?), the supplier, and whether a certification belongs to the supplier or the restaurant. A 2026 FAT review of 67 Michelin-starred restaurants found that none of their published menus named a boat, cited a seafood certification, or said whether their caviar was wild or farmed.'),
    ('Where the law does reach menus',
        'Some Gulf states — Alabama, Louisiana, Mississippi and Texas — now require restaurants to say when shrimp or other seafood is imported. Set your dining state on the Menu screen and FAT will mention it on the cards where it applies.'),
    ('How to ask',
        'Start friendly: “What can you tell me about the fish?” (a Seafood Watch suggestion). Ask out loud — two questions are plenty. Most servers will check with the kitchen, and many chefs are glad to talk about their suppliers. “I’ll check with the kitchen” is a fine answer. Close with: “Thank you — we like knowing where our food comes from.”'),
    ('What FAT doesn’t do here',
        'FAT doesn’t score or grade restaurants, and it never suggests a claim is false. It explains what a menu word says and what it leaves unsaid. Learn about your food.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('What a menu can and can’t tell you',
              style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 28, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          for (final (h, b) in _sections) ...[
            Text(h, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _menuBlue)),
            const SizedBox(height: 6),
            Text(b, style: const TextStyle(fontSize: 16, height: 1.35, color: FATTheme.textSecondary)),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}

// ── How to get a good read ──────────────────────────────────────────────────

class MenuReadTipsPill extends StatelessWidget {
  const MenuReadTipsPill({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => const MenuReadTipsSheet(),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: FATTheme.lightBlue,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lightbulb, size: 16, color: FATTheme.actionBlue),
          SizedBox(width: 6),
          Text(MenuReadTips.pill,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FATTheme.actionBlue)),
          SizedBox(width: 4),
          Icon(Icons.chevron_right, size: 16, color: FATTheme.actionBlue),
        ]),
      ),
    );
  }
}

class MenuReadTipsSheet extends StatelessWidget {
  const MenuReadTipsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(MenuReadTips.pill, style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          for (final (icon, title, body) in MenuReadTips.tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 24, color: FATTheme.actionBlue),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(body, style: const TextStyle(fontSize: 15, height: 1.35)),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}


// ── Menu photos ─────────────────────────────────────────────────────────────

/// The menu page photos as a row of thumbnails at the top of Dishes found.
class MenuPhotoStrip extends StatelessWidget {
  final List<String> paths;
  const MenuPhotoStrip({super.key, required this.paths});

  @override
  Widget build(BuildContext context) {
    final existing = paths.where((p) => File(p).existsSync()).toList();
    if (existing.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: existing.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, i) => Semantics(
          button: true,
          label: 'Menu photo ${i + 1} of ${existing.length}. Opens the whole page.',
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => MenuPhotoViewer(paths: existing, start: i),
            )),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(children: [
                Image.file(File(existing[i]),
                    width: existing.length == 1 ? 300 : 150, height: 150, fit: BoxFit.cover),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.open_in_full, size: 14, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu photos, whole page: swipe between pages, pinch to zoom.
class MenuPhotoViewer extends StatelessWidget {
  final List<String> paths;
  final int start;
  const MenuPhotoViewer({super.key, required this.paths, this.start = 0});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(paths.length == 1 ? 'Menu photo' : 'Menu photos'),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: start),
        itemCount: paths.length,
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 6,
          child: Center(child: Image.file(File(paths[i]), fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
