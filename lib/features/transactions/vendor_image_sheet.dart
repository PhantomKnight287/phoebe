import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/logos/photo_store.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/brands.dart';
import '../../domain/vendor_image.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/widgets/brand_tile.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/sheet.dart';
import '../common/txn_format.dart';

/// Lets the user choose the picture for [v]'s vendor, for all its payments.
/// Returns what went wrong, to show, or null.
Future<String?> chooseVendorImage(BuildContext context, WidgetRef ref, TxnView v) async {
  final PhotoStore? photos = ref.read(photoStoreProvider);
  final VendorImage before = VendorImage.parse(v.logo);
  // Taken now: the page may be gone by the time a picture is chosen.
  final repo = ref.read(categorizationRepositoryProvider);
  final picker = ref.read(imageFilePickerProvider);
  final Object? picked = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => _Sheet(title: 'Image for ${txnTitle(v)}', now: before, photos: photos != null),
  );
  if (picked == null) return null;
  VendorImage image;
  if (picked is VendorImage) {
    image = picked;
  } else {
    try {
      final Uint8List? bytes = await picker.pickImage();
      if (bytes == null) return null;
      image = PhotoImage(await photos!.save(await squarePng(bytes)));
    } catch (_) {
      Haptics.heavy();
      return 'That file is not a picture Phoebe can read.';
    }
  }
  final bool kept = await repo.setLogo(v.txn.id, image.stored);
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
  const _Sheet({required this.title, required this.now, required this.photos});
  final String title;
  final VendorImage now;
  final bool photos;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  final TextEditingController _search = TextEditingController();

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
    final List<Brand> shops = pickerShops.where((Brand b) => b.name.toLowerCase().contains(q)).toList();
    final List<Widget> own = q.isNotEmpty
        ? const <Widget>[]
        : <Widget>[
            if (widget.photos)
              BrandTile(label: 'Photo', icon: LucideIcons.image, selected: now is PhotoImage, onTap: () => done('photo')),
            BrandTile(
              label: 'Automatic',
              icon: LucideIcons.wandSparkles,
              selected: now is AutomaticImage,
              onTap: () => done(const AutomaticImage()),
            ),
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
              PhoebeTextField(controller: _search, hint: 'Search logos', onChanged: (_) => setState(() {})),
              const SizedBox(height: 12),
              Flexible(
                child: SizedBox(
                  height: 420,
                  // Built as it scrolls, so only logos that are seen are downloaded.
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: 86),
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
