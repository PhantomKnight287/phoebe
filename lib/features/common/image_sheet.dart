import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/logos/logo_search.dart';
import '../../data/logos/photo_store.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/brands.dart';
import '../../domain/vendor_image.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/brand_tile.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import 'txn_format.dart';

/// A picture the user chose, or what went wrong. Neither: they backed out.
class ImageChoice {
  const ImageChoice(this.image, {this.name}) : problem = null;
  const ImageChoice.failed(this.problem)
      : image = null,
        name = null;
  static const ImageChoice none = ImageChoice(null);
  final VendorImage? image;

  /// What a logo found by search is called.
  final String? name;
  final String? problem;
}

/// Asks for a picture: a photo, one found by name, a built-in logo, or
/// automatic. For shops, or else only from [brands], once something is typed.
/// A new picture is already saved as a file: whoever asks keeps it, or deletes it. [words] starts the search.
Future<ImageChoice> chooseImage(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required VendorImage now,
  List<Brand>? brands,
  String words = '',
  String automatic = 'Automatic',
}) async {
  // Taken now: the page may be gone by the time a picture is chosen.
  final PhotoStore? photos = ref.read(photoStoreProvider);
  final picker = ref.read(imageFilePickerProvider);
  final LogoSearch? search = photos == null ? null : ref.read(logoSearchProvider);
  final Object? picked = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) =>
        _Sheet(title: title, now: now, photos: photos != null, search: search, brands: brands, words: words, automatic: automatic),
  );
  if (picked == null) return ImageChoice.none;
  if (picked is VendorImage) return ImageChoice(picked);
  if (picked is FoundLogo) {
    // Kept like a photo, so it is there offline and Apple is not asked again.
    try {
      final List<int>? bytes = await search!.download(picked.url);
      if (bytes == null) throw const LogoSearchFailed();
      final String file = await photos!.save(await squarePng(Uint8List.fromList(bytes)));
      return ImageChoice(PhotoImage(file), name: picked.name);
    } catch (_) {
      Haptics.heavy();
      return const ImageChoice.failed('Could not download that logo. Check your connection.');
    }
  }
  try {
    final Uint8List? bytes = await picker.pickImage();
    if (bytes == null) return ImageChoice.none;
    return ImageChoice(PhotoImage(await photos!.save(await squarePng(bytes))));
  } catch (_) {
    Haptics.heavy();
    return const ImageChoice.failed('That file is not a picture Phoebe can read.');
  }
}

/// Lets the user choose the picture for [v]'s vendor, for all its payments.
/// Returns what went wrong, to show, or null.
Future<String?> chooseVendorImage(BuildContext context, WidgetRef ref, TxnView v) async {
  final PhotoStore? photos = ref.read(photoStoreProvider);
  final repo = ref.read(categorizationRepositoryProvider);
  final VendorImage before = VendorImage.parse(v.logo);
  final ImageChoice c = await chooseImage(context, ref, title: 'Image for ${txnTitle(v)}', now: before);
  if (c.image == null) return c.problem;
  final bool kept = await repo.setLogo(v.txn.id, c.image!.stored);
  if (kept && before is PhotoImage) await photos?.delete(before.file);
  await Haptics.success();
  return null;
}

/// The middle square of a picture, at most [side] pixels wide, as PNG.
Future<Uint8List> squarePng(Uint8List bytes, {int side = 256}) async {
  final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  // Shrunk while decoding: a camera photo in full would take 200 MB.
  final ui.Codec codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (int w, int h) {
      final double k = math.min(1, side / math.min(w, h));
      return ui.TargetImageSize(width: math.max(1, (w * k).round()), height: math.max(1, (h * k).round()));
    },
  );
  final ui.Image whole = (await codec.getNextFrame()).image;
  final int s = math.min(whole.width, whole.height);
  final ui.PictureRecorder rec = ui.PictureRecorder();
  ui.Canvas(rec).drawImage(whole, ui.Offset(-(whole.width - s) / 2, -(whole.height - s) / 2), ui.Paint());
  final ui.Picture picture = rec.endRecording();
  final ui.Image square = await picture.toImage(s, s);
  final ByteData? png = await square.toByteData(format: ui.ImageByteFormat.png);
  whole.dispose();
  picture.dispose();
  square.dispose();
  codec.dispose();
  return png!.buffer.asUint8List();
}

class _Sheet extends StatefulWidget {
  const _Sheet({required this.title, required this.now, required this.photos, required this.brands, required this.words, required this.automatic, this.search});

  /// What having no picture is called here.
  final String automatic;
  final String title;
  final VendorImage now;
  final bool photos;
  final List<Brand>? brands;
  final String words;
  final LogoSearch? search;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late final TextEditingController _search = TextEditingController(text: widget.words);

  /// What Apple's search gave for the words now typed; null before asking.
  List<FoundLogo>? _found;
  bool _busy = false;
  String? _problem;

  /// Each edit or search makes earlier answers out of date.
  int _turn = 0;

  void _typed() => setState(() {
        _turn++;
        _found = null;
        _busy = false;
        _problem = null;
      });

  Future<void> _more() async {
    if (_busy || widget.search == null || _search.text.trim().isEmpty) return;
    final int turn = ++_turn;
    setState(() {
      _busy = true;
      _problem = null;
    });
    List<FoundLogo>? found;
    String? problem;
    try {
      found = await widget.search!.find(_search.text);
      if (found.isEmpty) problem = 'Nothing found. Try the name of its app.';
    } on TooManySearches catch (e) {
      problem = 'Too many searches. Try again in ${_wait(e.wait)}.';
    } on LogoSearchFailed {
      problem = 'Could not search. Check your connection.';
    }
    if (!mounted || turn != _turn) return;
    setState(() {
      _busy = false;
      _found = found;
      _problem = problem;
    });
  }

  static String _wait(Duration d) {
    final int s = (d.inMilliseconds / 1000).ceil();
    if (s <= 90) return s == 1 ? '1 second' : '$s seconds';
    return '${(s / 60).ceil()} minutes';
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _search.text.trim().toLowerCase();
    final VendorImage now = widget.now;
    void done(Object what) => Navigator.of(context).pop(what);
    final bool forShops = widget.brands == null;
    final List<Brand> shops = q.isEmpty && !forShops
        ? const <Brand>[]
        : (widget.brands ?? pickerShops).where((Brand b) => b.name.toLowerCase().contains(q)).toList();
    final List<Widget> own = q.isNotEmpty
        ? const <Widget>[]
        : <Widget>[
            if (widget.photos)
              BrandTile(label: 'Photo', icon: LucideIcons.image, selected: now is PhotoImage, onTap: () => done('photo')),
            BrandTile(
              label: widget.automatic,
              icon: LucideIcons.wandSparkles,
              selected: now is AutomaticImage,
              onTap: () => done(const AutomaticImage()),
            ),
            if (forShops)
              BrandTile(label: 'No image', icon: LucideIcons.ban, selected: now is NoImage, onTap: () => done(const NoImage())),
          ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SheetScaffold(
        title: widget.title,
        child: Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PhoebeTextField(
                controller: _search,
                hint: 'Search logos',
                maxLength: 40,
                textInputAction: TextInputAction.search,
                onChanged: (_) => _typed(),
                onSubmitted: (_) => _more(),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SizedBox(
                  height: 420,
                  // Built as it scrolls, so only logos that are seen are downloaded.
                  child: CustomScrollView(
                    slivers: <Widget>[
                      SliverGrid.builder(
                        gridDelegate: _grid,
                        itemCount: own.length + shops.length,
                        itemBuilder: (BuildContext context, int i) {
                          if (i < own.length) return own[i];
                          final Brand b = shops[i - own.length];
                          return BrandTile(
                            label: b.name,
                            brand: b,
                            icon: LucideIcons.store,
                            selected: now is BrandImage && now.brand == b,
                            onTap: () => done(BrandImage(b)),
                          );
                        },
                      ),
                      if (q.isNotEmpty && widget.search != null) ...<Widget>[
                        if (_found == null || _found!.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  GhostKey(label: _busy ? 'Searching…' : 'Search more logos', onTap: _busy ? null : _more),
                                  const SizedBox(height: 6),
                                  Text(_problem ?? 'Sends only these words to Apple.', style: PhoebeText.caption(context.tokens)),
                                ],
                              ),
                            ),
                          )
                        else
                          SliverGrid.builder(
                            gridDelegate: _grid,
                            itemCount: _found!.length,
                            itemBuilder: (BuildContext context, int i) => _FoundTile(_found![i], onTap: () => done(_found![i])),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const SliverGridDelegate _grid =
      SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: 86);
}

class _FoundTile extends StatelessWidget {
  const _FoundTile(this.logo, {required this.onTap});
  final FoundLogo logo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final Widget waiting = CategoryIconButton(icon: LucideIcons.store, color: t.textSecondary, square: true);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.selection(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 9, 4, 0),
          child: Column(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.network(
                  '${logo.url}',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => waiting,
                  frameBuilder: (_, Widget image, int? frame, bool now) => frame == null && !now ? waiting : image,
                ),
              ),
              const SizedBox(height: 7),
              Text(logo.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.caption(t)),
            ],
          ),
        ),
      ),
    );
  }
}
