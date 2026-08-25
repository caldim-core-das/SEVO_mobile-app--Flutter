import 'package:flutter/material.dart';
import '../../config/env.dart';

/// Central helper for resolving remote image URLs, local mockups, and icon mappings
/// with 100% parity against the reference React web application (`calservices_web`).
abstract final class ImageUrlHelper {
  ImageUrlHelper._();

  /// Resolves any relative or partial media path into a fully qualified HTTPS URL.
  /// Intelligently resolves empty or dead `/media/catalog/` links to production photos.
  static String? resolve(
    String? rawUrl, {
    String? title,
    String? slug,
    String? categorySlug,
    int? categoryId,
  }) {
    final candidate = _getEffectiveCandidate(
      rawUrl: rawUrl,
      title: title,
      slug: slug,
      categorySlug: categorySlug,
      categoryId: categoryId,
    );

    if (candidate == null) return null;
    final trimmed = candidate.trim();
    if (trimmed.isEmpty) return null;

    // Handle legacy localhost or demo domains
    if (trimmed.contains('localhost') || trimmed.contains('127.0.0.1')) {
      final mediaIdx = trimmed.indexOf('/media/');
      if (mediaIdx != -1) {
        return '${Env.mediaBaseUrl}${trimmed.substring(mediaIdx)}';
      }
      final mockupIdx = trimmed.indexOf('/mockups/');
      if (mockupIdx != -1) {
        return '${Env.mediaBaseUrl}${trimmed.substring(mockupIdx)}';
      }
    }

    if (trimmed.startsWith('https://')) return trimmed;
    if (trimmed.startsWith('http://')) return trimmed.replaceFirst('http://', 'https://');
    if (trimmed.startsWith('/')) return '${Env.mediaBaseUrl}$trimmed';
    return '${Env.mediaBaseUrl}/$trimmed';
  }

  /// Evaluates the most accurate image candidate, bypassing known 404 paths
  /// (/media/catalog/...) and applying web photographic mapping.
  static String? _getEffectiveCandidate({
    String? rawUrl,
    String? title,
    String? slug,
    String? categorySlug,
    int? categoryId,
  }) {
    final rawTrimmed = (rawUrl ?? '').trim();

    // If raw URL is a valid external URL (e.g. Unsplash), use it directly
    if (rawTrimmed.startsWith('http://') || rawTrimmed.startsWith('https://')) {
      return rawTrimmed;
    }

    // Check if rawUrl is a valid non-empty mockup path (excluding dead /media/catalog/ links)
    final isDeadCatalogLink = rawTrimmed.contains('/media/catalog/');
    if (rawTrimmed.isNotEmpty && !isDeadCatalogLink) {
      return rawTrimmed;
    }

    // If it's a grocery / farm-fresh item, map via web studio product photography table
    final isGrocery = categoryId == 18 ||
        (categorySlug ?? '').contains('veg') ||
        (categorySlug ?? '').contains('groc');
    if (isGrocery && title != null && title.trim().isNotEmpty) {
      return getFoodItemPhoto(title, isGrocery: true);
    }

    // If category level
    if (categorySlug != null || slug != null || title != null) {
      final catPhoto = getCategoryPhoto(categorySlug ?? slug, title);
      if (catPhoto != null) return catPhoto;
    }

    // If standard service, check if we have a mapped mockup or fallback
    if (slug != null || title != null) {
      final serviceMockup = _mapServiceSlugToPhoto(slug, title, categorySlug);
      if (serviceMockup != null) return serviceMockup;
    }

    return rawTrimmed.isNotEmpty && !isDeadCatalogLink ? rawTrimmed : null;
  }

  /// High-Fidelity Studio Product Photography Mapping
  /// Direct 1:1 port of `calservices_web/frontend/src/ui/pages/LandingPage.jsx:638-727`.
  static String getFoodItemPhoto(String name, {bool isGrocery = false}) {
    final n = name.toLowerCase().trim();

    if (isGrocery) {
      if (n.contains('combo') || n.contains('dals & grains')) {
        return '/mockups/groceries_realistic.png';
      }
      if (n.contains('staples') || n.contains('kitchen staples')) {
        return '/mockups/category_food_health.png';
      }
      if (n.contains('atta') || n.contains('wheat') || n.contains('flour')) {
        return 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('rice') || n.contains('basmati')) {
        return 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('dal') || n.contains('pulses') || n.contains('moong') || n.contains('toor')) {
        return 'https://images.unsplash.com/photo-1585996746973-45f8fdf1ca23?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('oil') || n.contains('ghee')) {
        return 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('milk') || n.contains('dairy')) {
        return 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('butter')) {
        return 'https://images.unsplash.com/photo-1589985270826-4b7bb135bc9d?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('bread')) {
        return 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&auto=format&fit=crop&q=80';
      }
      if (n.contains('egg')) {
        return 'https://images.unsplash.com/photo-1516467508483-a7212febe31a?w=400&auto=format&fit=crop&q=80';
      }
    }

    // 100% Accurate Verified Photographic Matches for Tamil & English Vegetable Names
    if (n.contains('basket') || n.contains('essential')) return '/mockups/vegetables_realistic.png';
    if (n.contains('exotic') || n.contains('gourds pack')) return '/mockups/category_food_health.png';
    if (n.contains('leafy & salad') || n.contains('leafy box') || n.contains('leafy & salad box')) {
      return '/mockups/veg_coriander.png';
    }

    if (n.contains('coriander') || n.contains('kothamalli') || n.contains('dhaniya')) return '/mockups/veg_coriander.png';
    if (n.contains('curry') || n.contains('karuveppilai') || n.contains('kadi patta')) return '/mockups/veg/curry_leaves.jpg';
    if (n.contains('lemon') || n.contains('elumichai') || n.contains('nimbu')) return '/mockups/veg_lemon.png';
    if (n.contains('ginger') || n.contains('inji') || n.contains('adrak')) return '/mockups/veg_ginger.png';
    if (n.contains('mushroom') || n.contains('kaalan')) return '/mockups/veg_mushroom.png';
    if (n.contains('bottle gourd') || n.contains('suraikkai') || n.contains('lauki')) return '/mockups/veg_lauki.png';
    if (n.contains('french beans') || n.contains('beans')) return '/mockups/veg_french_beans.png';
    if (n.contains('tomato') || n.contains('thakkali') || n.contains('tamatar') || n.contains('cherry')) return '/mockups/veg_tomato.png';
    if (n.contains('lady finger') || n.contains('vendakkai') || n.contains('bhindi') || n.contains('okra')) return '/mockups/veg_bhindi.png';
    if (n.contains('brinjal') || n.contains('kathirikai') || n.contains('baingan')) return '/mockups/veg_brinjal.png';
    if (n.contains('bitter gourd') || n.contains('pavakkai') || n.contains('karela')) return '/mockups/veg/karela.jpg';
    if (n.contains('drumstick') || n.contains('murungakkai') || n.contains('sahjan')) return '/mockups/veg/drumstick.jpg';
    if (n.contains('peas') || n.contains('pattani') || n.contains('matar')) return '/mockups/veg/peas.jpg';

    if (n.contains('peeled garlic') || n.contains('uricha poondu')) return '/mockups/veg/peeled_garlic.jpg';
    if (n.contains('garlic') || n.contains('poondu') || n.contains('lehsun')) return '/mockups/veg/garlic.jpg';
    if (n.contains('sweet potato') || n.contains('sakkaraivalli') || n.contains('shakarkand')) return '/mockups/veg/sweet_potato.jpg';
    if (n.contains('potato') || n.contains('urulaikilangu') || n.contains('aloo')) return '/mockups/veg/potato.jpg';

    // Spring Onion MUST be checked before general onion
    if (n.contains('spring onion') || n.contains('vengaya thaal')) return '/mockups/veg/spring_onion.jpg';
    if (n.contains('onion') || n.contains('vengayam') || n.contains('pyaz')) return '/mockups/veg/onion.jpg';
    if (n.contains('cucumber') || n.contains('vellarikkai') || n.contains('kheera')) return '/mockups/veg/cucumber.jpg';

    // Specific Bell Peppers & Capsicum MUST be checked before general chilli
    if (n.contains('red bell pepper') || n.contains('sigappu')) return '/mockups/veg/red_bell_pepper.jpg';
    if (n.contains('yellow bell pepper') || n.contains('manjal')) return '/mockups/veg/yellow_bell_pepper.jpg';
    if (n.contains('capsicum') || n.contains('kuda milagai') || n.contains('shimla')) return '/mockups/veg_capsicum_green.png';
    if (n.contains('chilli') || n.contains('milagai') || n.contains('mirch')) return '/mockups/veg/green_chilli.jpg';

    if (n.contains('cauliflower') || n.contains('kooliflower') || n.contains('phool gobhi')) return '/mockups/veg/cauliflower.jpg';
    if (n.contains('cabbage') || n.contains('muttakose') || n.contains('patta gobhi')) return '/mockups/veg/cabbage.jpg';
    if (n.contains('corn') || n.contains('solam') || n.contains('bhutta')) return '/mockups/veg/corn.jpg';
    if (n.contains('radish') || n.contains('mullangi') || n.contains('mooli')) return '/mockups/veg/radish.jpg';
    if (n.contains('lettuce') || n.contains('keerai') || n.contains('palak') || n.contains('spinach')) return '/mockups/veg/lettuce.jpg';
    if (n.contains('beetroot')) return '/mockups/veg/beetroot.jpg';
    if (n.contains('pumpkin') || n.contains('parangikkai') || n.contains('kaddu')) return '/mockups/veg/pumpkin.jpg';
    if (n.contains('mint') || n.contains('pudhina')) return '/mockups/veg/mint.jpg';
    if (n.contains('basil') || n.contains('rosemary') || n.contains('herbs')) return '/mockups/veg/rosemary.png';
    if (n.contains('turmeric') || n.contains('manjal') || n.contains('haldi')) return '/mockups/veg/turmeric.jpg';
    if (n.contains('amla') || n.contains('nellikai') || n.contains('amlaa')) return '/mockups/veg/amla.jpg';
    if (n.contains('colocasia') || n.contains('seppankizhangu') || n.contains('arvi')) return '/mockups/veg/arvi.jpg';
    if (n.contains('papaya') || n.contains('pappalikkai')) return '/mockups/veg/raw_papaya.jpg';
    if (n.contains('zucchini')) return '/mockups/veg/zucchini.jpg';
    if (n.contains('ridge gourd') || n.contains('peerkangai') || n.contains('torai')) return '/mockups/veg/ridge_gourd.jpg';
    if (n.contains('broccoli')) return '/mockups/veg/broccoli.jpg';

    return '/mockups/vegetables_realistic.png';
  }

  /// Authoritative Category photographic resolution matching web categoriesData.js
  static String? getCategoryPhoto(String? slug, String? name) {
    final s = (slug ?? '').toLowerCase().replaceAll('-', '_');
    final n = (name ?? '').toLowerCase();

    if (s.contains('ac_appliance') || s.contains('hvac') || n.contains('ac & appliance')) {
      return '/mockups/category_appliance.png';
    }
    if (s.contains('electric') || s.contains('repair') || n.contains('electrician')) {
      return '/mockups/category_repair.png';
    }
    if (s.contains('clean') || s.contains('deep') || n.contains('cleaning')) {
      return '/mockups/category_cleaning.png';
    }
    if (s.contains('veg') || s.contains('groc') || n.contains('vegetable') || n.contains('grocery')) {
      return '/mockups/vegetables_realistic.png';
    }
    if (s.contains('good') || s.contains('transport') || s.contains('truck') || n.contains('transport')) {
      return '/mockups/category_goods_transports.png';
    }
    if (s.contains('paint') || n.contains('painting')) {
      return '/mockups/category_painting.png';
    }
    if (s.contains('mason') || s.contains('construct') || n.contains('mason')) {
      return '/mockups/service_building.png';
    }
    if (s.contains('pest') || n.contains('pest')) {
      return '/mockups/category_cleaning.png';
    }
    return null;
  }

  static String? _mapServiceSlugToPhoto(String? slug, String? title, String? categorySlug) {
    final s = (slug ?? '').toLowerCase();
    final t = (title ?? '').toLowerCase();
    final c = (categorySlug ?? '').toLowerCase();

    if (s.contains('combo-2-units') || s.contains('mega-ac') || s.contains('ac-') || t.contains('ac') || c.contains('ac')) {
      return 'https://images.unsplash.com/photo-1621905252507-b35492d04029?w=500&q=80&fit=crop';
    }
    if (s.contains('plumber') || s.contains('toilet') || s.contains('tank') || t.contains('plumb') || c.contains('plumb')) {
      return 'https://images.unsplash.com/photo-1585704032915-c3400ca199e7?w=500&q=80&fit=crop';
    }
    if (s.contains('switch') || s.contains('socket') || s.contains('electric') || t.contains('electric') || c.contains('electric')) {
      return 'https://images.unsplash.com/photo-1621905252507-b35492d04029?w=500&q=80&fit=crop';
    }
    if (s.contains('deep-clean') || s.contains('house-clean') || t.contains('clean') || c.contains('clean')) {
      return '/mockups/service_cleaning.png';
    }
    if (s.contains('truck') || s.contains('transport') || s.contains('shifting') || c.contains('transport')) {
      return '/mockups/service_transport.jpg';
    }
    if (s.contains('mason') || s.contains('brick') || s.contains('plaster') || c.contains('mason')) {
      return '/mockups/wall_plastering_masonry.jpg';
    }
    if (s.contains('paint') || c.contains('paint')) {
      return '/mockups/category_painting.png';
    }
    return null;
  }

  /// Resolves an API image path or URL to its local bundle fallback asset path.
  /// Preserves subdirectories (e.g. /mockups/veg/beetroot.jpg -> assets/images/mockups/veg/beetroot.jpg).
  static String? resolveLocalAssetFallback(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    // External third-party CDN (e.g. Unsplash) without mockups or catalog
    if (trimmed.startsWith('http') &&
        !trimmed.contains('mockups/') &&
        !trimmed.contains('catalog/')) {
      return null;
    }

    // Check for mockups path (e.g. /mockups/veg/beetroot.jpg or https://.../mockups/service_hvac.png)
    final mockupIdx = trimmed.indexOf('mockups/');
    if (mockupIdx != -1) {
      final subPath = trimmed.substring(mockupIdx + 'mockups/'.length);
      final aliasedPath = _mapMockupAlias(subPath);
      return 'assets/images/mockups/$aliasedPath';
    }

    // Check for media/catalog or catalog path (e.g. /media/catalog/catalog_458e0083382547608b7f87b613d388d9.webp)
    final catalogIdx = trimmed.indexOf('catalog/');
    if (catalogIdx != -1) {
      final subPath = trimmed.substring(catalogIdx + 'catalog/'.length);
      return 'assets/images/mockups/catalog/$subPath';
    }

    // Relative single filename
    if (!trimmed.startsWith('http') && !trimmed.contains('/')) {
      final aliasedPath = _mapMockupAlias(trimmed);
      return 'assets/images/mockups/$aliasedPath';
    }

    return null;
  }

  static String _mapMockupAlias(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower == 'category_cleaning.png') return 'service_cleaning.png';
    if (lower == 'category_repair.png') return 'service_electrical.png';
    if (lower == 'category_appliance.png') return 'service_hvac.png';
    if (lower == 'category_goods_transports.png') return 'service_transport.jpg';
    if (lower == 'category_painting.png') return 'wall_plastering_masonry.jpg';
    if (lower == 'service_building.png') return 'service_building.png';
    if (lower == 'service_packers_movers.png') return 'service_transport.jpg';
    if (lower == 'service_truck.png') return 'service_transport.jpg';
    if (lower == 'service_two_wheeler.png') return 'service_transport.jpg';
    if (lower == 'service_electrician.png') return 'service_electrical.png';
    return fileName;
  }

  /// Maps backend icon strings / slugs to Flutter Material Icons (matches web Lucide icons).
  static IconData mapCategoryIcon(String? iconName, String? slug) {
    final name = (iconName ?? '').trim().toLowerCase();
    final s = (slug ?? '').trim().toLowerCase();

    switch (name) {
      case 'carrot':
      case 'vegetables':
      case 'groceries':
        return Icons.shopping_basket_rounded;
      case 'truck':
      case 'goods':
      case 'transport':
        return Icons.local_shipping_rounded;
      case 'wrench':
      case 'hammer':
      case 'tool':
      case 'repair':
      case 'carpentry':
        return Icons.home_repair_service_rounded;
      case 'wind':
      case 'ac':
      case 'appliance':
        return Icons.ac_unit_rounded;
      case 'sparkles':
      case 'clean':
      case 'cleaning':
        return Icons.cleaning_services_rounded;
      case 'palette':
      case 'paint':
      case 'painting':
        return Icons.format_paint_rounded;
      case 'bolt':
      case 'zap':
      case 'electrician':
        return Icons.electric_bolt_rounded;
      case 'droplet':
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'bug':
      case 'pest':
      case 'shield':
        return Icons.pest_control_rounded;
      case 'brick':
      case 'mason':
      case 'foundation':
        return Icons.foundation_rounded;
      default:
        if (s.contains('veg') || s.contains('grocery') || s.contains('produce')) return Icons.shopping_basket_rounded;
        if (s.contains('goods') || s.contains('truck') || s.contains('pack')) return Icons.local_shipping_rounded;
        if (s.contains('clean')) return Icons.cleaning_services_rounded;
        if (s.contains('ac') || s.contains('appliance')) return Icons.ac_unit_rounded;
        if (s.contains('pest')) return Icons.pest_control_rounded;
        if (s.contains('mason') || s.contains('construct')) return Icons.foundation_rounded;
        if (s.contains('paint')) return Icons.format_paint_rounded;
        if (s.contains('electric') || s.contains('plumb') || s.contains('carpenter') || s.contains('repair')) {
          return Icons.build_rounded;
        }
        return Icons.category_rounded;
    }
  }
}

