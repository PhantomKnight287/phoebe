import 'brands.dart';

/// The image a user chose for a vendor, as `merchants.logo` stores it. Empty
/// text is no choice: Phoebe recognises the shop if it can.
sealed class VendorImage {
  const VendorImage();

  static VendorImage parse(String stored) {
    final int colon = stored.indexOf(':');
    final String rest = stored.substring(colon + 1);
    return switch (colon < 0 ? stored : stored.substring(0, colon)) {
      'none' => const NoImage(),
      'photo' => PhotoImage(rest),
      // A brand that is no longer listed falls back to automatic.
      'brand' when brandById(rest) != null => BrandImage(brandById(rest)!),
      _ => const AutomaticImage(),
    };
  }

  String get stored;
}

class AutomaticImage extends VendorImage {
  const AutomaticImage();
  @override
  String get stored => '';
}

class NoImage extends VendorImage {
  const NoImage();
  @override
  String get stored => 'none';
}

class BrandImage extends VendorImage {
  const BrandImage(this.brand);
  final Brand brand;
  @override
  String get stored => 'brand:${brand.id}';
}

class PhotoImage extends VendorImage {
  const PhotoImage(this.file);
  final String file;
  @override
  String get stored => 'photo:$file';
}
