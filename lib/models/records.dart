class Rule {
  const Rule({
    required this.ruleSet,
    required this.prefColumn,
    required this.targetColumn,
    required this.operatorName,
    required this.weight,
    this.note,
  });

  final String ruleSet;
  final String prefColumn;
  final String targetColumn;
  final String operatorName;
  final int weight;
  final String? note;
}

class FitRow {
  const FitRow({
    required this.column,
    required this.label,
    required this.ok,
    required this.weight,
    required this.detail,
  });

  final String column;
  final String label;
  final bool ok;
  final int weight;
  final String detail;
}

class Scored {
  const Scored({
    required this.matchedUserId,
    required this.matchedName,
    required this.matchType,
    required this.score,
    required this.matchedOn,
    required this.fits,
    this.listingId,
    this.listingKind,
  });

  final String matchedUserId;
  final String matchedName;
  final String? listingId;
  final String? listingKind;
  final String matchType;
  final int score;
  final List<String> matchedOn;
  final List<FitRow> fits;

  String get band {
    if (score >= 80) {
      return 'Great match';
    }
    if (score >= 60) {
      return 'Good match';
    }
    return 'Fair match';
  }

  String get plusLine =>
      fits.where((row) => row.ok).map((row) => '+ ${row.label}').join(' ');
}

class SessionUser {
  SessionUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.photo,
    this.role,
  });

  final String id;
  String name;
  String email;
  final String phone;
  String? photo;
  String? role;
}

class HomeListing {
  HomeListing({
    required this.id,
    required this.userId,
    required this.ownerName,
    required this.kind,
    required this.listingType,
    required this.title,
    required this.area,
    required this.landmark,
    required this.pincode,
    required this.furniture,
    required this.amenities,
    required this.nearby,
    required this.photos,
    this.buildingName,
    this.societyName,
    this.possession,
    this.bhk,
    this.rent,
    this.deposit,
    this.maintenance,
    this.parking,
    this.consent = false,
    this.status = 'published',
    this.accurateMatching = false,
    this.livingThere,
    this.someoneLeaving,
    this.personsLeaving,
    this.personsRequired,
    this.brokerage,
    this.perPerson = false,
    this.pgName,
    this.city = 'Ahmedabad',
    this.cover,
    this.shareSingle = false,
    this.singleRent,
    this.singleDeposit,
    this.singleMaintenance,
    this.shareDouble = false,
    this.doubleRent,
    this.doubleDeposit,
    this.doubleMaintenance,
    this.shareTriple = false,
    this.tripleRent,
    this.tripleDeposit,
    this.tripleMaintenance,
    this.ownerPref,
  });

  final String id;
  final String userId;
  final String ownerName;
  final String kind;
  final String listingType;
  final String title;
  final String? buildingName;
  final String? societyName;
  final String area;
  final String landmark;
  final String pincode;
  final DateTime? possession;
  final String? bhk;
  final double? rent;
  final double? deposit;
  final double? maintenance;
  final List<String> furniture;
  final List<String> amenities;
  final String? parking;
  final Map<String, String> nearby;
  final List<String> photos;
  final bool consent;
  final String status;
  final bool accurateMatching;
  final bool? livingThere;
  final bool? someoneLeaving;
  final int? personsLeaving;
  final int? personsRequired;
  final double? brokerage;
  final bool perPerson;
  final String? pgName;
  final String city;
  final String? cover;
  final bool shareSingle;
  final double? singleRent;
  final double? singleDeposit;
  final double? singleMaintenance;
  final bool shareDouble;
  final double? doubleRent;
  final double? doubleDeposit;
  final double? doubleMaintenance;
  final bool shareTriple;
  final double? tripleRent;
  final double? tripleDeposit;
  final double? tripleMaintenance;
  OwnerWish? ownerPref;

  double? rentFor(String? occupancy) {
    if (listingType != 'pg') {
      return rent;
    }
    if (occupancy == 'single' && shareSingle) {
      return singleRent;
    }
    if (occupancy == 'double' && shareDouble) {
      return doubleRent;
    }
    if (occupancy == 'triple' && shareTriple) {
      return tripleRent;
    }
    final rents = <double>[
      if (shareSingle && singleRent != null) singleRent!,
      if (shareDouble && doubleRent != null) doubleRent!,
      if (shareTriple && tripleRent != null) tripleRent!,
    ]..sort();
    if (rents.isEmpty) {
      return null;
    }
    return rents.first;
  }
}

class OwnerWish {
  OwnerWish({
    this.lookingFor,
    this.smokerAllowed,
    this.drinkerAllowed,
    this.lateAllowed,
  });

  String? lookingFor;
  bool? smokerAllowed;
  bool? drinkerAllowed;
  bool? lateAllowed;
}

class FlatsPerson {
  FlatsPerson({
    required this.userId,
    required this.name,
    required this.city,
    required this.office,
    this.photo,
    this.dob,
    this.languages = const [],
    this.tenantType,
    this.smoker,
    this.drinker,
    this.wake,
    this.food,
    this.pets,
    this.cooking,
    this.autoPost = true,
  });

  final String userId;
  final String name;
  final String? photo;
  final DateTime? dob;
  final String city;
  final List<String> languages;
  final String? tenantType;
  final String office;
  final bool? smoker;
  final bool? drinker;
  final String? wake;
  final String? food;
  final bool? pets;
  final bool? cooking;
  final bool autoPost;
}

class FlatsWish {
  FlatsWish({
    this.areas = const [],
    this.types = const [],
    this.bhks = const [],
    this.occupancy,
    this.furnishing,
    this.amenities = const [],
    this.maxBudget,
    this.moveIn,
    this.commuteFrom = '',
    this.maxCommute,
    this.parking,
    this.pets,
    this.food,
  });

  final List<String> areas;
  final List<String> types;
  final List<String> bhks;
  final String? occupancy;
  final String? furnishing;
  final List<String> amenities;
  final double? maxBudget;
  final DateTime? moveIn;
  final String commuteFrom;
  final int? maxCommute;
  final String? parking;
  final bool? pets;
  final String? food;
}

class MatePerson {
  MatePerson({
    required this.userId,
    required this.name,
    required this.office,
    this.photo,
    this.gender,
    this.food,
    this.smoking,
    this.drinking,
    this.cleanliness,
    this.cooking,
    this.pets,
    this.moveIn,
    this.maxBudget,
    this.city = 'Ahmedabad',
    this.autoPost = true,
  });

  final String userId;
  final String name;
  final String? photo;
  final String city;
  final String? gender;
  final String? food;
  final String? smoking;
  final String? drinking;
  final String? cleanliness;
  final String? cooking;
  final bool? pets;
  final String office;
  final DateTime? moveIn;
  final double? maxBudget;
  final bool autoPost;
}

class MateWish {
  MateWish({
    this.gender,
    this.food,
    this.smoking,
    this.drinking,
    this.cleanliness,
    this.cooking,
    this.pets,
    this.moveFlexible = false,
    this.maxCommute,
    this.maxBudget,
  });

  final String? gender;
  final String? food;
  final String? smoking;
  final String? drinking;
  final String? cleanliness;
  final String? cooking;
  final bool? pets;
  final bool moveFlexible;
  final int? maxCommute;
  final double? maxBudget;
}

class SwipeRecord {
  SwipeRecord({
    required this.id,
    required this.userId,
    required this.action,
    required this.via,
    this.listingId,
    this.listingKind,
    this.targetUserId,
  });

  final String id;
  final String userId;
  final String? listingId;
  final String? listingKind;
  final String? targetUserId;
  final String action;
  final String via;
}

class ChatRecord {
  ChatRecord({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.firstMessage,
    required this.at,
    this.listingId,
    this.listingKind,
    this.toName = '',
  });

  final String id;
  final String fromId;
  final String toId;
  final String toName;
  final String? listingId;
  final String? listingKind;
  final String firstMessage;
  final DateTime at;
}

class FlatsDraft {
  String city = 'Ahmedabad';
  DateTime? dob;
  List<String> languages = ['Gujarati', 'Hindi'];
  List<String> areas = [];
  List<String> types = [];
  List<String> bhks = [];
  String? furnishing;
  List<String> amenities = [];
  double? maxBudget;
  DateTime? moveIn;
  String office = '';
  int? maxCommute;
  String? occupancy;
  String? parking;
  bool? smoker;
  bool? drinker;
  String? wake;
  String? food;
  bool? pets;
  bool? cooking;
  String? tenantType;
  bool autoPost = true;

  void toggle(List<String> values, String value) {
    if (values.contains(value)) {
      values.remove(value);
    } else {
      values.add(value);
    }
  }
}

class MateDraft {
  String? gender;
  String? food;
  String? smoking;
  String? drinking;
  String? cleanliness;
  String? cooking;
  bool? pets;
  String office = '';
  int? maxCommute;
  DateTime? moveIn;
  double? maxBudget;
  bool moveFlexible = false;
  String? prefGender;
  String? prefFood;
  String? prefSmoking;
  String? prefDrinking;
  String? prefCleanliness;
  String? prefCooking;
  bool? prefPets;
  bool autoPost = true;
}

class ListingDraft {
  String? listingType;
  bool? livingThere;
  bool? someoneLeaving;
  int? personsLeaving;
  int? personsRequired;
  String building = '';
  String society = '';
  String area = '';
  String landmark = '';
  String pincode = '';
  DateTime? possession;
  String? bhk;
  double? rent;
  double? deposit;
  double? maintenance;
  double? brokerage;
  bool perPerson = false;
  List<String> furniture = [];
  List<String> amenities = [];
  String? parking;
  List<String> photos = [];
  bool consent = false;
  String title = '';
  bool? accurate;
  String? lookingFor;
  bool? smokerAllowed;
  bool? drinkerAllowed;
  bool? lateAllowed;
  String pgName = '';
  Set<String> sharings = {};
  double? singleRent;
  double? singleDeposit;
  double? singleMaintenance;
  double? doubleRent;
  double? doubleDeposit;
  double? doubleMaintenance;
  double? tripleRent;
  double? tripleDeposit;
  double? tripleMaintenance;

  bool get isRow => listingType == 'rowhouse' || listingType == 'bungalow';

  void toggle(List<String> values, String value) {
    if (values.contains(value)) {
      values.remove(value);
    } else {
      values.add(value);
    }
  }
}
