import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:homizi/config/app_config.dart';
import 'package:homizi/data/catalog.dart';
import 'package:homizi/data/places.dart';
import 'package:homizi/data/rule_seed.dart';
import 'package:homizi/engine/matching.dart';
import 'package:homizi/format.dart';
import 'package:homizi/models/records.dart';
import 'package:homizi/services/gateway.dart';

class HomiziStore extends ChangeNotifier {
  HomiziStore({
    required this.gateway,
    this.splashDelay = const Duration(milliseconds: 400),
  }) : rules = List<Rule>.of(matchingRuleSeed);

  final HomiziGateway gateway;
  final Duration splashDelay;
  final List<String> stack = ['splash'];
  final List<Rule> rules;

  SessionUser? user;
  FlatsDraft flatsDraft = FlatsDraft();
  MateDraft mateDraft = MateDraft();
  ListingDraft listingDraft = ListingDraft();
  FlatsPerson? myFlats;
  FlatsWish? myFlatsWish;
  MatePerson? myMate;
  MateWish? myMateWish;

  final List<HomeListing> ownListings = [];
  final List<HomeListing> remoteHomes = [];
  final List<MatePerson> remoteMates = [];
  final List<FlatsPerson> remoteSeekers = [];
  final List<SwipeRecord> swipes = [];
  final List<ChatRecord> chats = [];

  List<Scored> flatMatches = [];
  List<Scored> mateMatches = [];
  List<Scored> ownerMatches = [];

  String? error;
  String? banner;
  bool busy = false;
  int tab = 0;
  String searchText = '';
  String? searchArea;
  HomeListing? openedListing;
  Scored? openedScore;
  String? visitUserId;
  String draftMessage = '';
  String messageVia = 'button';
  bool messageIsListing = false;

  final Random _random = Random.secure();

  String get stage => stack.last;
  bool get connected => gateway.connected;

  bool get showBack =>
      stack.length > 1 &&
      stage != 'shell' &&
      stage != 'beforeRole' &&
      stage != 'splash';

  /// UUID v4. A per-session counter collided on the first listing each reload.
  String nextId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  List<String> get tabs {
    if (stage == 'beforeRole' || user?.role == null) {
      return const ['Home', 'Profile'];
    }
    return switch (user?.role) {
      'tenant_flats' => const ['Home', 'Search', 'Chats', 'Profile'],
      'tenant_flatmate' => const [
        'Home',
        'Search',
        'Roommates',
        'Chats',
        'Profile',
      ],
      'owner' => const ['Home', 'My Listings', 'Matches', 'Chats', 'Profile'],
      'broker' => const ['Home', 'Listings', 'Leads', 'Chats', 'Profile'],
      'pg_owner' => const ['Home', 'My PG', 'Enquiries', 'Chats', 'Profile'],
      _ => const ['Home', 'Profile'],
    };
  }

  List<HomeListing> get listings {
    final mine = ownListings;
    final demo = connected ? remoteHomes : demoListings();
    return [...demo, ...mine];
  }

  List<MatePerson> get mates {
    final demo = connected ? remoteMates : demoMates();
    if (myMate == null) {
      return demo;
    }
    return [
      ...demo.where((person) => person.userId != myMate!.userId),
      myMate!,
    ];
  }

  List<FlatsPerson> get seekers {
    final demo = connected ? remoteSeekers : demoSeekers();
    if (myFlats == null) {
      return demo;
    }
    return [
      ...demo.where((person) => person.userId != myFlats!.userId),
      myFlats!,
    ];
  }

  List<HomeListing> get myListings {
    final id = user?.id;
    if (id == null) {
      return const [];
    }
    return [
      for (final listing in listings)
        if (listing.userId == id) listing,
    ];
  }

  Future<void> finishSplash() async {
    if (stage != 'splash') {
      return;
    }
    final existing = user ?? await gateway.restoreUser();
    if (existing == null) {
      reset('register');
      return;
    }
    user = existing;
    if (existing.role == null || existing.role!.isEmpty) {
      reset('beforeRole');
      return;
    }
    tab = 0;
    reset('shell');
    if (!connected) {
      return;
    }
    try {
      if (existing.role == 'tenant_flats') {
        final bundle = await gateway.listFlatMatches();
        flatMatches = bundle.scores;
        remoteHomes
          ..clear()
          ..addAll(bundle.homes);
      } else if (existing.role == 'tenant_flatmate') {
        final bundle = await gateway.listMateMatches();
        mateMatches = bundle.scores;
        remoteMates
          ..clear()
          ..addAll(bundle.mates);
      } else if (existing.role == 'owner') {
        final bundle = await gateway.listTenantMatches();
        ownerMatches = bundle.scores;
        remoteSeekers
          ..clear()
          ..addAll(bundle.seekers);
      }
      notifyListeners();
    } on GateFailure {
      // The home is open. Scores load again the next time they save.
    }
  }

  void go(String next) {
    stack.add(next);
    error = null;
    notifyListeners();
  }

  void back() {
    if (!showBack) {
      return;
    }
    stack.removeLast();
    error = null;
    notifyListeners();
  }

  void reset(String next) {
    stack
      ..clear()
      ..add(next);
    error = null;
    notifyListeners();
  }

  void touch() {
    error = null;
    notifyListeners();
  }

  void setTab(int index) {
    tab = index;
    notifyListeners();
  }

  void setSearch(String value) {
    searchText = value;
    notifyListeners();
  }

  void setSearchArea(String? area) {
    searchArea = searchArea == area ? null : area;
    notifyListeners();
  }

  Future<void> continueStep() async {
    if (busy) {
      return;
    }
    switch (stage) {
      case 'register':
        await _sendCode();
      case 'otp':
        await _verify();
      case 'otpDone':
        banner = null;
        reset('beforeRole');
      case 'flatsDetails':
        _need(_flatsDetailsError(), 'flatsCommute');
      case 'flatsCommute':
        _need(
          flatsDraft.maxCommute == null ? 'Choose a max commute.' : null,
          'flatsPrefs',
        );
      case 'flatsPrefs':
        _need(_flatsPrefError(), 'flatsScoring');
      case 'flatsScoring':
        await _saveFlats();
      case 'flatsDone':
        banner = null;
        tab = 1;
        reset('shell');
      case 'mateChoices':
        _need(_mateChoiceError(), 'mateCommute', before: _copyMatePrefs);
      case 'mateCommute':
        _need(_mateCommuteError(), 'matePrefs');
      case 'matePrefs':
        _need(_matePrefError(), 'mateScoring');
      case 'mateScoring':
        await _saveMate();
      case 'mateDone':
        banner = null;
        tab = 2;
        reset('shell');
      case 'listKind':
        _need(
          listingDraft.listingType == null ? 'Choose what to list.' : null,
          _afterKind(),
        );
      case 'sharedQ':
        _need(_sharedError(), 'place');
      case 'place':
        _need(_placeError(), 'bhk');
      case 'bhk':
        _need(
          listingDraft.bhk == null ? 'Choose a BHK.' : null,
          listingDraft.isRow ? 'furniture' : 'price',
        );
      case 'price':
        _need(_priceError(), 'furniture');
      case 'furniture':
        go(user?.role == 'pg_owner' ? 'amenities' : 'amenities');
      case 'amenities':
        go('parking');
      case 'parking':
        _need(
          listingDraft.parking == null ? 'Choose parking.' : null,
          'photos',
        );
      case 'photos':
        _need(photoGap(listingDraft.photos), _afterPhotos());
      case 'consent':
        _need(listingDraft.consent ? null : 'Accept the terms.', 'preview');
      case 'preview':
        await _fromPreview();
      case 'ownerPrefs':
        _need(_ownerPrefError(), 'ownerScoring');
      case 'ownerScoring':
        await _publish(accurate: true);
      case 'published':
        _leavePublished();
      case 'pgName':
        _need(
          listingDraft.pgName.trim().isEmpty ? 'Add the PG name.' : null,
          'pgArea',
        );
      case 'pgArea':
        _need(
          listingDraft.area.isEmpty ? 'Choose an area.' : null,
          'pgSharings',
        );
      case 'pgSharings':
        _need(
          listingDraft.sharings.isEmpty ? 'Choose a sharing.' : null,
          'pgPrices',
        );
      case 'pgPrices':
        _need(_pgPriceError(), 'furniture');
      default:
        break;
    }
  }

  void _need(String? problem, String next, {void Function()? before}) {
    if (problem != null) {
      error = problem;
      notifyListeners();
      return;
    }
    before?.call();
    go(next);
  }

  String? _flatsDetailsError() {
    final draft = flatsDraft;
    if (draft.dob == null) return 'Add your date of birth.';
    if (draft.languages.isEmpty) return 'Choose a language.';
    if (draft.areas.isEmpty) return 'Choose an area.';
    if (draft.types.isEmpty) return 'Choose what you are looking for.';
    if (draft.bhks.isEmpty) return 'Choose a BHK.';
    if (draft.furnishing == null) return 'Choose furnishing.';
    if (draft.amenities.isEmpty) return 'Choose an amenity.';
    if (draft.maxBudget == null) return 'Add your maximum rent.';
    if (draft.moveIn == null) return 'Choose a move-in month.';
    if (areaIn(draft.office) == null) {
      return 'Add an Ahmedabad office, college or business address.';
    }
    if (draft.food == null) return 'Choose food.';
    if (draft.smoker == null) return 'Choose smoking.';
    if (draft.drinker == null) return 'Choose drinking.';
    if (draft.wake == null) return 'Choose early awake or night owl.';
    if (draft.pets == null) return 'Choose pets.';
    if (draft.cooking == null) return 'Choose cooking.';
    if (draft.tenantType == null) return 'Choose family or bachelor.';
    return null;
  }

  String? _flatsPrefError() {
    if (flatsDraft.occupancy == null) return 'Choose an occupancy type.';
    if (flatsDraft.parking == null) return 'Choose parking.';
    if (flatsDraft.maxBudget == null) return 'Add a budget.';
    return null;
  }

  String? _mateChoiceError() {
    final draft = mateDraft;
    if (draft.gender == null) return 'Choose a gender.';
    if (draft.food == null) return 'Choose food.';
    if (draft.smoking == null) return 'Choose smoking.';
    if (draft.drinking == null) return 'Choose drinking.';
    if (draft.cleanliness == null) return 'Choose cleanliness.';
    if (draft.cooking == null) return 'Choose cooking.';
    return null;
  }

  void _copyMatePrefs() {
    final draft = mateDraft;
    draft.prefGender = draft.gender == 'prefer_not_to_say'
        ? 'both'
        : draft.gender;
    draft.prefFood = draft.food;
    draft.prefSmoking = draft.smoking;
    draft.prefDrinking = draft.drinking;
    draft.prefCleanliness = draft.cleanliness;
    draft.prefCooking = draft.cooking;
    draft.prefPets = draft.pets;
  }

  String? _mateCommuteError() {
    if (areaIn(mateDraft.office) == null) {
      return 'Add an Ahmedabad office or college address.';
    }
    if (mateDraft.maxCommute == null) return 'Choose a max commute.';
    return null;
  }

  String? _matePrefError() {
    final draft = mateDraft;
    if (draft.prefGender == null ||
        draft.prefFood == null ||
        draft.prefSmoking == null ||
        draft.prefDrinking == null ||
        draft.prefCleanliness == null ||
        draft.prefCooking == null ||
        draft.prefPets == null ||
        draft.maxCommute == null) {
      return 'Finish the roommate preferences.';
    }
    if (draft.moveFlexible == null) return 'Choose move-in flexibility.';
    return null;
  }

  String _afterKind() {
    if (listingDraft.listingType == 'shared_room') {
      return 'sharedQ';
    }
    return 'place';
  }

  String? _sharedError() {
    final draft = listingDraft;
    if (user?.role == 'broker') {
      if (draft.someoneLeaving == null) {
        return 'Say if someone is leaving.';
      }
      if (draft.someoneLeaving == true && draft.personsLeaving == null) {
        return 'How many persons are leaving?';
      }
      if (draft.personsRequired == null) {
        return 'How many persons are required?';
      }
      return null;
    }
    if (draft.livingThere == null) {
      return 'Say if you are living there.';
    }
    return null;
  }

  String? _placeError() {
    final draft = listingDraft;
    if (draft.isRow) {
      if (draft.society.trim().isEmpty || draft.area.isEmpty) {
        return 'Choose the society.';
      }
    } else if (draft.building.trim().isEmpty || draft.area.isEmpty) {
      return 'Choose the building.';
    }
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(draft.pincode)) {
      return 'Pincode was not filled.';
    }
    if (!draft.isRow && draft.possession == null) {
      return 'Choose possession.';
    }
    return null;
  }

  String? _priceError() {
    if (listingDraft.rent == null) return 'Add the rent.';
    if (listingDraft.deposit == null) return 'Add the deposit.';
    if (listingDraft.maintenance == null) return 'Add the maintenance.';
    if (user?.role == 'broker' && listingDraft.brokerage == null) {
      return 'Add the brokerage.';
    }
    if (user?.role == 'broker' && listingDraft.perPerson == null) {
      return 'Choose per person or for the home.';
    }
    return null;
  }

  String _afterPhotos() {
    if (user?.role == 'pg_owner' || listingDraft.isRow) {
      return 'preview';
    }
    return 'consent';
  }

  String? _ownerPrefError() {
    final draft = listingDraft;
    if (draft.lookingFor == null) return 'Who are you looking for?';
    if (draft.smokerAllowed == null) return 'Is a smoker allowed?';
    if (draft.drinkerAllowed == null) return 'Is a drinker allowed?';
    if (draft.lateAllowed == null) return 'Is late coming allowed?';
    return null;
  }

  String? _pgPriceError() {
    final draft = listingDraft;
    if (draft.sharings.contains('single') && draft.singleRent == null) {
      return 'Add the single rent.';
    }
    if (draft.sharings.contains('double') && draft.doubleRent == null) {
      return 'Add the double rent.';
    }
    if (draft.sharings.contains('triple') && draft.tripleRent == null) {
      return 'Add the triple rent.';
    }
    return null;
  }

  Future<void> _sendCode() async {
    final name = _pendingName.trim();
    final email = _pendingEmail.trim();
    final phone = indianMobileE164(_pendingPhone);
    if (name.length < 2) {
      error = 'Add your full name.';
      notifyListeners();
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      error = 'Add a valid email.';
      notifyListeners();
      return;
    }
    if (phone == null) {
      error = indianMobileInvalidMessage;
      notifyListeners();
      return;
    }
    if (_pendingPhoto == null) {
      error = photoRequiredMessage;
      notifyListeners();
      return;
    }
    _pendingPhoneE164 = phone;
    await _run(() async {
      await gateway.sendOtp(phone);
      go('otp');
    });
  }

  String _pendingName = '';
  String _pendingEmail = '';
  String _pendingPhone = '';
  String? _pendingPhoto;
  String? _pendingPhoneE164;
  String otpCode = '';

  String get pendingName => _pendingName;
  String get pendingEmail => _pendingEmail;
  String get pendingPhone => _pendingPhone;
  String? get pendingPhoto => _pendingPhoto;
  String? get pendingPhoneE164 => _pendingPhoneE164;

  void editRegister({
    String? name,
    String? email,
    String? phone,
    String? photo,
  }) {
    if (name != null) _pendingName = name;
    if (email != null) _pendingEmail = email;
    if (phone != null) _pendingPhone = phone;
    if (photo != null) _pendingPhoto = photo;
    error = null;
    if (photo != null) notifyListeners();
  }

  void editOtp(String value) {
    otpCode = value.replaceAll(RegExp(r'\D'), '');
    if (otpCode.length > 6) {
      otpCode = otpCode.substring(0, 6);
    }
    error = null;
  }

  Future<void> _verify() async {
    final phone = _pendingPhoneE164;
    if (phone == null) {
      error = indianMobileInvalidMessage;
      notifyListeners();
      return;
    }
    if (otpCode.length != 6) {
      error = 'Enter the 6-digit code.';
      notifyListeners();
      return;
    }
    await _run(() async {
      final id = await gateway.verifyOtp(phone, otpCode);
      user = SessionUser(
        id: id,
        name: _pendingName.trim(),
        email: _pendingEmail.trim(),
        phone: phone,
        photo: _pendingPhoto,
      );
      await gateway.saveUser(user!);
      banner = 'Phone verified';
      go('otpDone');
    });
  }

  Future<void> _run(Future<void> Function() body) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await body();
    } on GateFailure catch (failure) {
      error = failure.message;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void chooseTenant() {
    final role = user?.role;
    if (role == 'tenant_flats' && myFlats != null) {
      tab = 1;
      reset('shell');
      return;
    }
    if (role == 'tenant_flatmate' && myMate != null) {
      tab = 2;
      reset('shell');
      return;
    }
    go('tenantChoice');
  }

  void chooseFlats() {
    user?.role = 'tenant_flats';
    flatsDraft = FlatsDraft();
    go('flatsDetails');
    _run(() => gateway.saveUser(user!));
  }

  void chooseMate() {
    user?.role = 'tenant_flatmate';
    mateDraft = MateDraft();
    go('mateChoices');
    _run(() => gateway.saveUser(user!));
  }

  void chooseOwner() => _chooseLister('owner');
  void chooseBroker() => _chooseLister('broker');
  void choosePg() {
    if (myListings.any((listing) => listing.kind == 'pg')) {
      user?.role = 'pg_owner';
      tab = 0;
      reset('shell');
      _run(() => gateway.saveUser(user!));
      return;
    }
    user?.role = 'pg_owner';
    listingDraft = ListingDraft();
    go('pgName');
    _run(() => gateway.saveUser(user!));
  }

  void _chooseLister(String role) {
    user?.role = role;
    final kind = role == 'broker' ? 'broker' : 'owner';
    final already = myListings.any((listing) => listing.kind == kind);
    if (already) {
      tab = 0;
      reset('shell');
      _run(() => gateway.saveUser(user!));
      return;
    }
    listingDraft = ListingDraft();
    go('listKind');
    _run(() => gateway.saveUser(user!));
  }

  Future<void> _saveFlats() async {
    final person = user;
    if (person == null) return;
    final draft = flatsDraft;
    final profile = FlatsPerson(
      userId: person.id,
      name: person.name,
      photo: person.photo,
      dob: draft.dob,
      city: draft.city,
      languages: List.of(draft.languages),
      tenantType: draft.tenantType,
      office: draft.office,
      smoker: draft.smoker,
      drinker: draft.drinker,
      wake: draft.wake,
      food: draft.food,
      pets: draft.pets,
      cooking: draft.cooking,
      autoPost: true,
    );
    final wish = FlatsWish(
      areas: List.of(draft.areas),
      types: List.of(draft.types),
      bhks: List.of(draft.bhks),
      occupancy: draft.occupancy,
      furnishing: draft.furnishing,
      amenities: List.of(draft.amenities),
      maxBudget: draft.maxBudget,
      moveIn: draft.moveIn,
      commuteFrom: draft.office,
      maxCommute: draft.maxCommute,
      parking: draft.parking,
      pets: draft.pets,
      food: draft.food,
    );
    await _run(() async {
      await gateway.saveFlats(profile, wish);
      myFlats = profile;
      myFlatsWish = wish;
      await _loadMatches();
      go('flatsDone');
    });
  }

  Future<void> _saveMate() async {
    final person = user;
    if (person == null) return;
    final draft = mateDraft;
    final profile = MatePerson(
      userId: person.id,
      name: person.name,
      photo: person.photo,
      gender: draft.gender,
      food: draft.food,
      smoking: draft.smoking,
      drinking: draft.drinking,
      cleanliness: draft.cleanliness,
      cooking: draft.cooking,
      pets: draft.pets,
      office: draft.office,
      moveIn: draft.moveIn,
      maxBudget: draft.maxBudget,
      autoPost: true,
    );
    final wish = MateWish(
      gender: draft.prefGender,
      food: draft.prefFood,
      smoking: draft.prefSmoking,
      drinking: draft.prefDrinking,
      cleanliness: draft.prefCleanliness,
      cooking: draft.prefCooking,
      pets: draft.prefPets,
      moveFlexible: draft.moveFlexible ?? false,
      maxCommute: draft.maxCommute,
      maxBudget: draft.maxBudget,
    );
    await _run(() async {
      await gateway.saveMate(profile, wish);
      myMate = profile;
      myMateWish = wish;
      await _loadMatches();
      go('mateDone');
    });
  }

  Future<void> _fromPreview() async {
    final pg = user?.role == 'pg_owner';
    if (!pg && listingDraft.title.trim().isEmpty) {
      error = 'Add a title.';
      notifyListeners();
      return;
    }
    if (user?.role == 'owner') {
      go('accurate');
      return;
    }
    await _publish(accurate: false);
  }

  void accurateAnswer(bool yes) {
    listingDraft.accurate = yes;
    if (yes) {
      go('ownerPrefs');
      return;
    }
    _publish(accurate: false);
  }

  Future<void> _publish({required bool accurate}) async {
    final person = user;
    if (person == null) return;
    final isPg = person.role == 'pg_owner';
    final listing = _listingFromDraft(person, accurate: accurate, isPg: isPg);
    final blocker = publishBlocker(
      kind: listing.kind,
      listingType: listing.listingType,
      title: listing.title,
      consent: listing.consent,
      rent: listing.rent,
      shareSingle: listing.shareSingle,
      shareDouble: listing.shareDouble,
      shareTriple: listing.shareTriple,
      singleRent: listing.singleRent,
      doubleRent: listing.doubleRent,
      tripleRent: listing.tripleRent,
    );
    if (blocker != null) {
      error = blocker;
      notifyListeners();
      return;
    }
    await _run(() async {
      await gateway.saveListing(listing);
      ownListings.add(listing);
      await _loadMatches();
      go('published');
    });
  }

  HomeListing _listingFromDraft(
    SessionUser person, {
    required bool accurate,
    required bool isPg,
  }) {
    final draft = listingDraft;
    final kind = isPg
        ? 'pg'
        : person.role == 'broker'
        ? 'broker'
        : 'owner';
    return HomeListing(
      id: nextId(),
      userId: person.id,
      ownerName: person.name,
      kind: kind,
      listingType: isPg ? 'pg' : draft.listingType!,
      title: isPg ? draft.pgName.trim() : draft.title.trim(),
      buildingName: draft.building.trim().isEmpty
          ? null
          : draft.building.trim(),
      societyName: draft.society.trim().isEmpty ? null : draft.society.trim(),
      area: draft.area,
      landmark: draft.landmark,
      pincode: draft.pincode,
      possession: draft.possession,
      bhk: draft.bhk,
      rent: draft.isRow || isPg ? null : draft.rent,
      deposit: draft.isRow || isPg ? null : draft.deposit,
      maintenance: draft.isRow || isPg ? null : draft.maintenance,
      furniture: List.of(draft.furniture),
      amenities: List.of(draft.amenities),
      parking: draft.parking,
      nearby: nearbyFor(draft.pincode),
      photos: List.of(draft.photos),
      consent: isPg || draft.isRow ? false : draft.consent,
      status: 'published',
      accurateMatching: accurate,
      livingThere: draft.livingThere,
      someoneLeaving: draft.someoneLeaving,
      personsLeaving: draft.personsLeaving,
      personsRequired: draft.personsRequired,
      brokerage: draft.brokerage,
      perPerson: draft.perPerson ?? false,
      pgName: isPg ? draft.pgName.trim() : null,
      shareSingle: draft.sharings.contains('single'),
      singleRent: draft.singleRent,
      singleDeposit: draft.singleDeposit,
      singleMaintenance: draft.singleMaintenance,
      shareDouble: draft.sharings.contains('double'),
      doubleRent: draft.doubleRent,
      doubleDeposit: draft.doubleDeposit,
      doubleMaintenance: draft.doubleMaintenance,
      shareTriple: draft.sharings.contains('triple'),
      tripleRent: draft.tripleRent,
      tripleDeposit: draft.tripleDeposit,
      tripleMaintenance: draft.tripleMaintenance,
      ownerPref: accurate
          ? OwnerWish(
              lookingFor: draft.lookingFor,
              smokerAllowed: draft.smokerAllowed,
              drinkerAllowed: draft.drinkerAllowed,
              lateAllowed: draft.lateAllowed,
            )
          : null,
    );
  }

  void _leavePublished() {
    final ownerNo = user?.role == 'owner' && listingDraft.accurate == false;
    banner = 'Published';
    if (ownerNo) {
      reset('beforeRole');
      return;
    }
    tab = 0;
    reset('shell');
  }

  Future<void> _loadMatches() async {
    gateway.stageSample(
      rules: rules,
      flatsWish: myFlatsWish,
      flatsPerson: myFlats,
      mateWish: myMateWish,
      matePerson: myMate,
      homes: List<HomeListing>.of(listings),
      mates: List<MatePerson>.of(mates),
      seekers: List<FlatsPerson>.of(seekers),
      ownerListings: List<HomeListing>.of(myListings),
    );
    if (user != null && myFlatsWish != null && myFlats != null) {
      final bundle = await gateway.listFlatMatches();
      flatMatches = bundle.scores;
      if (connected) {
        remoteHomes
          ..clear()
          ..addAll(bundle.homes);
      }
    } else {
      flatMatches = [];
    }
    if (myMate != null && myMateWish != null) {
      final bundle = await gateway.listMateMatches();
      mateMatches = bundle.scores;
      if (connected) {
        remoteMates
          ..clear()
          ..addAll(bundle.mates);
      }
    } else {
      mateMatches = [];
    }
    final tenants = await gateway.listTenantMatches();
    ownerMatches = tenants.scores;
    if (connected) {
      remoteSeekers
        ..clear()
        ..addAll(tenants.seekers);
    }
  }

  void applyBuilding(String name) {
    listingDraft.building = name;
    final place = autofillBuilding(name);
    if (place != null) {
      listingDraft.area = place.area;
      listingDraft.landmark = place.landmark;
      listingDraft.pincode = place.pincode;
    }
    touch();
  }

  void applySociety(String name) {
    listingDraft.society = name;
    final place = autofillSociety(name);
    if (place != null) {
      listingDraft.area = place.area;
      listingDraft.landmark = place.landmark;
      listingDraft.pincode = place.pincode;
    }
    touch();
  }

  void applyPgArea(String area) {
    final place = ahmedabadAreas[area];
    if (place == null) return;
    listingDraft.area = place.area;
    listingDraft.landmark = place.landmark;
    listingDraft.pincode = place.pincode;
    touch();
  }

  void addNextPhoto() {
    for (final label in photoSequence) {
      if (!listingDraft.photos.contains(label)) {
        listingDraft.photos.add(label);
        touch();
        return;
      }
    }
  }

  List<Scored> get visibleFlatMatches {
    return [
      for (final match in flatMatches)
        if (_textMatch(match) && !_dismissed(match.listingId)) match,
    ];
  }

  List<Scored> get visibleMateMatches {
    return [
      for (final match in mateMatches)
        if (_textMatch(match) && !_liked(match.matchedUserId)) match,
    ];
  }

  bool _textMatch(Scored match) {
    final listing = listingById(match.listingId);
    final blob = [
      match.matchedName,
      listing?.area ?? '',
      listing?.title ?? '',
      listing?.pgName ?? '',
    ].join(' ').toLowerCase();
    if (searchArea != null && listing != null && listing.area != searchArea) {
      if (match.matchType == 'flat') return false;
    }
    if (searchArea != null && match.matchType == 'flatmate') {
      final person = mateById(match.matchedUserId);
      if (person != null && areaIn(person.office) != searchArea) return false;
    }
    final query = searchText.trim().toLowerCase();
    if (query.isEmpty) return true;
    return blob.contains(query);
  }

  bool _dismissed(String? listingId) {
    if (listingId == null || user == null) return false;
    return swipes.any(
      (swipe) =>
          swipe.userId == user!.id &&
          swipe.listingId == listingId &&
          (swipe.action == 'skip' || swipe.action == 'interested'),
    );
  }

  bool _liked(String userId) {
    final me = user?.id;
    if (me == null) return false;
    return swipes.any(
      (swipe) =>
          swipe.userId == me &&
          swipe.targetUserId == userId &&
          swipe.action == 'like',
    );
  }

  HomeListing? listingById(String? id) {
    if (id == null) return null;
    for (final listing in listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  MatePerson? mateById(String id) {
    for (final person in mates) {
      if (person.userId == id) return person;
    }
    return null;
  }

  FlatsPerson? seekerById(String id) {
    for (final person in seekers) {
      if (person.userId == id) return person;
    }
    return null;
  }

  void openListing(String id) {
    final listing = listingById(id);
    if (listing == null) return;
    openedListing = listing;
    openedScore = _scoreForListing(id);
    go('detail');
  }

  Scored? _scoreForListing(String id) {
    for (final match in flatMatches) {
      if (match.listingId == id) return match;
    }
    return null;
  }

  void openFits() {
    if (openedScore == null && visitUserId != null) {
      openedScore = _scoreForPerson(visitUserId!);
    }
    go('fits');
  }

  Scored? _scoreForPerson(String id) {
    for (final match in [...mateMatches, ...ownerMatches, ...flatMatches]) {
      if (match.matchedUserId == id) return match;
    }
    return null;
  }

  void openVisit(String userId) {
    visitUserId = userId;
    openedScore = _scoreForPerson(userId);
    go('visit');
  }

  Future<void> actOnListing(String action, {required String via}) async {
    final listing = openedListing;
    final person = user;
    if (listing == null || person == null) return;
    if (action == 'interested') {
      messageVia = via;
      messageIsListing = true;
      draftMessage = propertyInterestMessage(
        name: listing.ownerName,
        bhk: listing.bhk,
        listingType: listing.listingType,
        area: listing.area,
        rent: inr(listing.rentFor(myFlatsWish?.occupancy) ?? listing.rent ?? 0),
      );
      go('message');
      return;
    }
    await _storeSwipe(
      action: action,
      via: via,
      listingId: listing.id,
      listingKind: listing.kind,
    );
    banner = action == 'save' ? 'Saved to listings' : null;
    if (action == 'skip') {
      if (stage == 'detail') back();
    }
    notifyListeners();
  }

  Future<void> sendDraft() async {
    final person = user;
    if (person == null) return;
    final text = draftMessage.trim();
    if (text.isEmpty) {
      error = 'Write a message.';
      notifyListeners();
      return;
    }
    if (messageIsListing && openedListing != null) {
      final listing = openedListing!;
      await _storeSwipe(
        action: 'interested',
        via: messageVia,
        listingId: listing.id,
        listingKind: listing.kind,
      );
      final chat = ChatRecord(
        id: nextId(),
        fromId: person.id,
        toId: listing.userId,
        toName: listing.ownerName,
        listingId: listing.id,
        listingKind: listing.kind,
        firstMessage: text,
        at: DateTime.now(),
      );
      await _run(() async {
        await gateway.saveChat(chat);
        chats.insert(0, chat);
        banner = 'Message sent';
        tab = tabs.indexOf('Chats');
        reset('shell');
      });
      return;
    }
    final to = visitUserId;
    if (to == null) return;
    final chat = ChatRecord(
      id: nextId(),
      fromId: person.id,
      toId: to,
      toName: personName(to),
      firstMessage: text,
      at: DateTime.now(),
    );
    await _run(() async {
      await gateway.saveChat(chat);
      chats.insert(0, chat);
      banner = 'Message sent';
      tab = tabs.indexOf('Chats');
      reset('shell');
    });
  }

  Future<void> likePerson(String userId, {required String via}) async {
    await _storeSwipe(action: 'like', via: via, targetUserId: userId);
    banner = 'Liked (saved)';
    notifyListeners();
  }

  void messagePerson(String userId) {
    visitUserId = userId;
    messageIsListing = false;
    messageVia = 'button';
    draftMessage = roommateInterestMessage(personName(userId));
    go('message');
  }

  Future<void> _storeSwipe({
    required String action,
    required String via,
    String? listingId,
    String? listingKind,
    String? targetUserId,
  }) async {
    final person = user;
    if (person == null) return;
    final swipe = SwipeRecord(
      id: nextId(),
      userId: person.id,
      action: action,
      via: via,
      listingId: listingId,
      listingKind: listingKind,
      targetUserId: targetUserId,
    );
    swipes.removeWhere(
      (row) =>
          row.userId == person.id &&
          row.action == action &&
          row.listingId == listingId &&
          row.targetUserId == targetUserId,
    );
    swipes.add(swipe);
    if (connected) {
      await _run(() async {
        await gateway.saveSwipe(swipe);
        try {
          await _loadMatches();
        } on GateFailure {
          // The swipe is stored. The next open reads scores again.
        }
      });
    } else {
      notifyListeners();
    }
  }

  String personName(String id) {
    if (id == user?.id) return user!.name;
    return mateById(id)?.name ??
        seekerById(id)?.name ??
        _ownerName(id) ??
        'HOMIZI';
  }

  String? _ownerName(String id) {
    for (final listing in listings) {
      if (listing.userId == id) return listing.ownerName;
    }
    return null;
  }

  String? personPhoto(String id) {
    if (id == user?.id) return user?.photo;
    return mateById(id)?.photo ?? seekerById(id)?.photo;
  }

  String personRole(String id) {
    if (id == user?.id) return user?.role ?? '';
    if (mateById(id) != null) return 'tenant_flatmate';
    if (seekerById(id) != null) return 'tenant_flats';
    for (final listing in listings) {
      if (listing.userId == id) {
        if (listing.kind == 'pg') return 'pg_owner';
        if (listing.kind == 'broker') return 'broker';
        return 'owner';
      }
    }
    return '';
  }

  List<HomeListing> listingsFor(String userId) {
    return [
      for (final listing in listings)
        if (listing.userId == userId) listing,
    ];
  }

  List<HomeListing> savedListings() {
    final me = user?.id;
    if (me == null) return const [];
    return [
      for (final swipe in swipes)
        if (swipe.userId == me && swipe.action == 'save')
          if (listingById(swipe.listingId) != null)
            listingById(swipe.listingId)!,
    ];
  }

  void editMessage(String value) {
    draftMessage = value;
  }

  void switchRole() {
    user?.role = null;
    banner = null;
    tab = 0;
    reset('beforeRole');
    final person = user;
    if (person != null) {
      _run(() => gateway.saveUser(person));
    }
  }

  void setAutoPost(bool value) {
    if (myFlats != null) {
      myFlats = FlatsPerson(
        userId: myFlats!.userId,
        name: myFlats!.name,
        photo: myFlats!.photo,
        dob: myFlats!.dob,
        city: myFlats!.city,
        languages: myFlats!.languages,
        tenantType: myFlats!.tenantType,
        office: myFlats!.office,
        smoker: myFlats!.smoker,
        drinker: myFlats!.drinker,
        wake: myFlats!.wake,
        food: myFlats!.food,
        pets: myFlats!.pets,
        cooking: myFlats!.cooking,
        autoPost: value,
      );
    }
    if (myMate != null) {
      myMate = MatePerson(
        userId: myMate!.userId,
        name: myMate!.name,
        photo: myMate!.photo,
        gender: myMate!.gender,
        food: myMate!.food,
        smoking: myMate!.smoking,
        drinking: myMate!.drinking,
        cleanliness: myMate!.cleanliness,
        cooking: myMate!.cooking,
        pets: myMate!.pets,
        office: myMate!.office,
        moveIn: myMate!.moveIn,
        maxBudget: myMate!.maxBudget,
        autoPost: value,
      );
    }
    banner = value ? 'Profile posted' : 'Profile hidden';
    notifyListeners();
  }

  void logout() {
    user = null;
    myFlats = null;
    myFlatsWish = null;
    myMate = null;
    myMateWish = null;
    ownListings.clear();
    swipes.clear();
    chats.clear();
    flatMatches = [];
    mateMatches = [];
    ownerMatches = [];
    banner = null;
    otpCode = '';
    reset('register');
  }

  void startAnotherListing() {
    listingDraft = ListingDraft();
    if (user?.role == 'pg_owner') {
      go('pgName');
      return;
    }
    go('listKind');
  }
}
