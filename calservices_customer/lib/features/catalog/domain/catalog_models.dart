import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import '../../../core/network/response_normalizer.dart';
import '../../../core/utils/image_url_helper.dart';

/// Subcategory model under a primary category.
class Subcategory extends Equatable {
  const Subcategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.icon,
    this.image,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? icon;
  final String? image;

  factory Subcategory.fromJson(Map<String, dynamic> json) {
    return Subcategory(
      id: parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString(),
      icon: json['icon']?.toString(),
      image: ImageUrlHelper.resolve(
        json['image']?.toString() ?? json['image_url']?.toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        if (description != null) 'description': description,
        if (icon != null) 'icon': icon,
        if (image != null) 'image': image,
      };

  @override
  List<Object?> get props => [id, name, slug, description, icon, image];
}

/// Business flow classification distinguishing quick-commerce grocery from scheduled service bookings.
enum CatalogFlowType {
  /// Quick commerce: instant/express delivery, items cart, quantity (+/-), delivery address, grocery checkout
  grocery,

  /// Service booking: technicians, packages, inclusions/exclusions, date/time slot picker, advance deposit
  serviceBooking,
}

/// Service category model.
class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.icon,
    this.image,
    this.displayOrder = 0,
    this.isActive = true,
    this.subcategories = const [],
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? icon;
  final String? image;
  final int displayOrder;
  final bool isActive;
  final List<Subcategory> subcategories;

  /// Determines whether this category represents a quick-commerce grocery catalog or scheduled services.
  ///
  /// Fixed 2026-09-01: dropped the `id == 18` shortcut. Category IDs are
  /// assigned by the admin portal and are not guaranteed to stay fixed —
  /// keying flow detection to a specific numeric ID risks misclassifying
  /// whatever category the admin happens to give that ID to next. The
  /// backend has no explicit "flow type" field, so name/slug keyword
  /// matching is still the only signal available; it is applied uniformly
  /// here rather than short-circuited by an ID that could be reassigned.
  CatalogFlowType get flowType {
    final slugLower = slug.toLowerCase().replaceAll('-', '_');
    final nameLower = name.toLowerCase();
    if (slugLower == 'vegetables_groceries' ||
        slugLower == 'farm_fresh_vegetables_groceries' ||
        slugLower == 'vegetables_and_groceries' ||
        slugLower == 'farm_fresh' ||
        slugLower.contains('vegetable') ||
        slugLower.contains('grocer') ||
        nameLower.contains('vegetable') ||
        nameLower.contains('grocer')) {
      return CatalogFlowType.grocery;
    }
    return CatalogFlowType.serviceBooking;
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    final rawSub = json['subcategories'] ?? json['subs'] ?? json['services'];
    final List<dynamic> subList;
    if (rawSub is List) {
      subList = rawSub;
    } else if (rawSub is Map && rawSub['results'] is List) {
      subList = rawSub['results'] as List;
    } else if (rawSub is Map && rawSub['data'] is List) {
      subList = rawSub['data'] as List;
    } else {
      subList = const [];
    }

    final rawImage = json['image']?.toString() ?? json['image_url']?.toString();
    final catName = json['name']?.toString() ?? '';
    final catSlug = json['slug']?.toString() ?? '';
    final resolvedImage = ImageUrlHelper.resolve(
      rawImage,
      title: catName,
      slug: catSlug,
      categorySlug: catSlug,
      categoryId: parseIntOrNull(json['id']),
    );

    return Category(
      id: parseInt(json['id']),
      name: catName,
      slug: catSlug,
      description: (json['description'] ?? json['desc'])?.toString(),
      icon: json['icon']?.toString(),
      image: resolvedImage,
      // API returns 'sort_order' — 'display_order' is the legacy field name
      displayOrder: parseInt(json['sort_order'] ?? json['display_order']),
      isActive: parseBoolOrDefault(json['is_active'] ?? json['active'], true),
      subcategories: subList
          .whereType<Map>()
          .map((m) => Subcategory.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        if (description != null) 'description': description,
        if (icon != null) 'icon': icon,
        if (image != null) 'image': image,
        'display_order': displayOrder,
        'is_active': isActive,
        'subcategories': subcategories.map((s) => s.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        id,
        name,
        slug,
        description,
        icon,
        image,
        displayOrder,
        isActive,
        subcategories,
      ];
}

/// FAQ item for a service.
class ServiceFaq extends Equatable {
  const ServiceFaq({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;

  factory ServiceFaq.fromJson(Map<String, dynamic> json) {
    return ServiceFaq(
      question: (json['question'] ?? json['q'] ?? '').toString(),
      answer: (json['answer'] ?? json['a'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'question': question,
        'answer': answer,
      };

  @override
  List<Object?> get props => [question, answer];
}

/// Service item model with money parsing and metadata.
class ServiceItem extends Equatable {
  const ServiceItem({
    required this.id,
    required this.title,
    required this.slug,
    required this.price,
    this.discountedPrice,
    this.unit,
    this.shortDescription,
    this.description,
    this.durationMinutes = 60,
    this.rating = 4.8,
    this.reviewCount = 0,
    this.categoryId,
    this.categoryName,
    this.categorySlug,
    this.subcategoryName,
    this.subcategorySlug,
    this.imageUrl,
    this.isPopular = false,
    this.isEssential = false,
    this.inclusions = const [],
    this.exclusions = const [],
    this.faqs = const [],
  });

  final int id;
  final String title;
  final String slug;
  final Decimal price;
  final Decimal? discountedPrice;
  final String? unit;
  final String? shortDescription;
  final String? description;
  final int durationMinutes;
  final double rating;
  final int reviewCount;
  final int? categoryId;
  final String? categoryName;
  final String? categorySlug;
  final String? subcategoryName;
  final String? subcategorySlug;
  final String? imageUrl;
  final bool isPopular;
  final bool isEssential;
  final List<String> inclusions;
  final List<String> exclusions;
  final List<ServiceFaq> faqs;

  Decimal get effectivePrice => discountedPrice ?? price;
  bool get hasDiscount => discountedPrice != null && discountedPrice! < price;
  Decimal get mrp => hasDiscount ? price : ((price * Decimal.fromInt(12)) / Decimal.fromInt(10)).toDecimal();

  /// Determines whether this item belongs to the quick-commerce grocery flow or scheduled service booking.
  ///
  /// Fixed 2026-09-01: dropped the `categoryId == 18` shortcut, matching
  /// [Category.flowType] above — admin-assigned category IDs aren't a
  /// stable signal for this, so only the name/slug keyword match is used.
  CatalogFlowType get flowType {
    final catSlugLower = (categorySlug ?? '').toLowerCase().replaceAll('-', '_');
    final catNameLower = (categoryName ?? '').toLowerCase();
    final srvSlugLower = slug.toLowerCase();
    if (catSlugLower == 'vegetables_groceries' ||
        catSlugLower == 'farm_fresh_vegetables_groceries' ||
        catSlugLower == 'vegetables_and_groceries' ||
        catSlugLower == 'farm_fresh' ||
        catSlugLower.contains('vegetable') ||
        catSlugLower.contains('grocer') ||
        catNameLower.contains('vegetable') ||
        catNameLower.contains('grocer') ||
        srvSlugLower.startsWith('veg-') ||
        srvSlugLower.contains('beetroot')) {
      return CatalogFlowType.grocery;
    }
    return CatalogFlowType.serviceBooking;
  }

  /// Formatted weight/unit string for grocery items (defaults to '500 g' or '1 unit' if unspecified).
  String get displayUnit {
    if (unit != null && unit!.isNotEmpty) return unit!;
    if (shortDescription != null && shortDescription!.contains(RegExp(r'\d+\s*(g|kg|ml|L|pcs|pack|bunch)', caseSensitive: false))) {
      return shortDescription!;
    }
    return '500 g';
  }

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    final rawInc = json['inclusions'] ?? json['includes'];
    final incList = rawInc is List ? rawInc : const [];

    final rawExc = json['exclusions'] ?? json['excludes'];
    final excList = rawExc is List ? rawExc : const [];

    final rawFaq = json['faqs'] ?? json['faq'];
    final faqList = rawFaq is List ? rawFaq : const [];

    // Safely resolve image: check image, service_image, and image_url ignoring empty strings
    String? rawImage;
    final imgCandidate = json['image']?.toString();
    final srvImgCandidate = json['service_image']?.toString();
    final imgUrlCandidate = json['image_url']?.toString();

    if (imgCandidate != null && imgCandidate.trim().isNotEmpty) {
      rawImage = imgCandidate;
    } else if (srvImgCandidate != null && srvImgCandidate.trim().isNotEmpty) {
      rawImage = srvImgCandidate;
    } else if (imgUrlCandidate != null && imgUrlCandidate.trim().isNotEmpty) {
      rawImage = imgUrlCandidate;
    }

    final title = (json['title'] ?? json['name'] ?? '').toString();
    final slug = json['slug']?.toString() ?? '';
    final categoryId = parseIntOrNull(
      json['category_id'] ??
          (json['category'] is Map ? json['category']['id'] : json['category']),
    );
    final categorySlug = json['category_slug']?.toString() ??
        (json['category'] is Map ? json['category']['slug']?.toString() : null);

    return ServiceItem(
      id: parseInt(json['id']),
      title: title,
      slug: slug,
      price: parseMoney(json['price'] ?? json['base_price'] ?? 0),
      discountedPrice: parseMoneyOrNull(json['discounted_price']),
      unit: json['unit']?.toString(),
      shortDescription: json['short_description']?.toString(),
      description: json['description']?.toString(),
      // API returns 'duration' as string (e.g. '3 hrs') — parse to minutes.
      // Fall back to 'duration_minutes' int if present.
      durationMinutes: _parseDurationMinutes(
        json['duration']?.toString(),
        json['duration_minutes'],
      ),
      rating: parseDoubleOrNull(json['rating']) ?? 4.8,
      reviewCount: parseInt(json['review_count']),
      categoryId: categoryId,
      categoryName: json['category_name']?.toString() ??
          (json['category'] is Map ? json['category']['name']?.toString() : null),
      categorySlug: categorySlug,
      subcategoryName: json['subcategory_name']?.toString() ?? json['service_name']?.toString(),
      subcategorySlug: json['subcategory_slug']?.toString() ?? json['service_slug']?.toString(),
      imageUrl: ImageUrlHelper.resolve(
        rawImage,
        title: title,
        slug: slug,
        categorySlug: categorySlug,
        categoryId: categoryId,
      ),
      // API returns 'popular' (not 'is_popular') — check both for forward-compat
      isPopular: parseBoolOrDefault(json['popular'] ?? json['is_popular'], false),
      isEssential: parseBoolOrDefault(json['is_essential'] ?? json['essential'], false),
      inclusions: incList.map((e) => e.toString()).toList(),
      exclusions: excList.map((e) => e.toString()).toList(),
      faqs: faqList
          .whereType<Map>()
          .map((m) => ServiceFaq.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'slug': slug,
        'price': price.toString(),
        if (discountedPrice != null) 'discounted_price': discountedPrice.toString(),
        if (unit != null) 'unit': unit,
        if (shortDescription != null) 'short_description': shortDescription,
        if (description != null) 'description': description,
        'duration_minutes': durationMinutes,
        'rating': rating,
        'review_count': reviewCount,
        if (categoryId != null) 'category_id': categoryId,
        if (categoryId != null) 'category': categoryId,
        if (categoryName != null) 'category_name': categoryName,
        if (categorySlug != null) 'category_slug': categorySlug,
        if (subcategoryName != null) 'subcategory_name': subcategoryName,
        if (subcategorySlug != null) 'subcategory_slug': subcategorySlug,
        if (imageUrl != null) 'image': imageUrl,
        'is_popular': isPopular,
        'is_essential': isEssential,
        'inclusions': inclusions,
        'exclusions': exclusions,
        'faqs': faqs.map((f) => f.toJson()).toList(),
      };

  @override
  List<Object?> get props => [
        id,
        title,
        slug,
        price,
        discountedPrice,
        shortDescription,
        description,
        durationMinutes,
        rating,
        reviewCount,
        categoryId,
        categoryName,
        categorySlug,
        subcategoryName,
        subcategorySlug,
        imageUrl,
        isPopular,
        isEssential,
        inclusions,
        exclusions,
        faqs,
      ];
}

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Parses the API's string duration ('3 hrs', '45 mins', '1.5 hours') to minutes.
/// Falls back to [rawMinutes] int if the string is absent/unparseable, then to 60.
int _parseDurationMinutes(String? durationStr, dynamic rawMinutes) {
  // Prefer the direct int field if available
  if (rawMinutes != null) {
    final parsed = int.tryParse(rawMinutes.toString());
    if (parsed != null && parsed > 0) return parsed;
  }

  if (durationStr == null || durationStr.trim().isEmpty) return 60;

  final s = durationStr.toLowerCase().trim();

  // Try parsing patterns like '3 hrs', '45 mins', '1.5 hours', '90 min', '2h'
  final numMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(s);
  if (numMatch == null) return 60;
  final value = double.tryParse(numMatch.group(1) ?? '') ?? 1.0;

  if (s.contains('hr') || s.contains('hour') || s.contains('h')) {
    return (value * 60).round();
  } else if (s.contains('min') || s.contains('m')) {
    return value.round();
  }
  // Fallback: assume hours if number is small, minutes if large
  return value < 10 ? (value * 60).round() : value.round();
}
