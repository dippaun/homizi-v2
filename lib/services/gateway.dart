import 'dart:convert';

import 'package:homizi/config/app_config.dart';
import 'package:homizi/data/rule_seed.dart';
import 'package:homizi/engine/matching.dart';
import 'package:homizi/models/records.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Scores and the people or homes they describe.
/// A connected gateway fills [homes], [mates], or [seekers] from the RPC.
class MatchBundle {
  const MatchBundle({
    required this.scores,
    this.homes = const [],
    this.mates = const [],
    this.seekers = const [],
  });

  final List<Scored> scores;
  final List<HomeListing> homes;
  final List<MatePerson> mates;
  final List<FlatsPerson> seekers;
}

class GateFailure implements Exception {
  GateFailure(this.message);
  final String message;
}

abstract class HomiziGateway {
  bool get connected;
  Future<void> sendOtp(String phoneE164);
  Future<String> verifyOtp(String phoneE164, String code);
  Future<void> saveUser(SessionUser user);
  Future<void> saveFlats(FlatsPerson person, FlatsWish wish);
  Future<void> saveMate(MatePerson person, MateWish wish);
  Future<void> saveListing(HomeListing listing);
  Future<void> saveSwipe(SwipeRecord swipe);
  Future<void> saveChat(ChatRecord chat);

  /// Offline sample inputs. The database reads its own rows and ignores this.
  void stageSample({
    List<Rule> rules = const [],
    FlatsWish? flatsWish,
    FlatsPerson? flatsPerson,
    MateWish? mateWish,
    MatePerson? matePerson,
    List<HomeListing> homes = const [],
    List<MatePerson> mates = const [],
    List<FlatsPerson> seekers = const [],
    List<HomeListing> ownerListings = const [],
  });

  /// Signed-in person from the current auth session, when their profile row exists.
  Future<SessionUser?> restoreUser();

  Future<MatchBundle> listFlatMatches();
  Future<MatchBundle> listMateMatches();
  Future<MatchBundle> listTenantMatches();
}

class LocalGateway implements HomiziGateway {
  LocalGateway({this.restored});

  final SessionUser? restored;
  List<Rule> _rules = matchingRuleSeed;
  FlatsWish? _flatsWish;
  FlatsPerson? _flatsPerson;
  MateWish? _mateWish;
  MatePerson? _matePerson;
  List<HomeListing> _homes = const [];
  List<MatePerson> _mates = const [];
  List<FlatsPerson> _seekers = const [];
  List<HomeListing> _ownerListings = const [];

  @override
  bool get connected => false;

  @override
  void stageSample({
    List<Rule> rules = const [],
    FlatsWish? flatsWish,
    FlatsPerson? flatsPerson,
    MateWish? mateWish,
    MatePerson? matePerson,
    List<HomeListing> homes = const [],
    List<MatePerson> mates = const [],
    List<FlatsPerson> seekers = const [],
    List<HomeListing> ownerListings = const [],
  }) {
    _rules = rules.isEmpty ? matchingRuleSeed : rules;
    _flatsWish = flatsWish;
    _flatsPerson = flatsPerson;
    _mateWish = mateWish;
    _matePerson = matePerson;
    _homes = homes;
    _mates = mates;
    _seekers = seekers;
    _ownerListings = ownerListings;
  }

  @override
  Future<SessionUser?> restoreUser() async => restored;

  @override
  Future<MatchBundle> listFlatMatches() async {
    final wish = _flatsWish;
    final person = _flatsPerson;
    if (wish == null || person == null) {
      return const MatchBundle(scores: []);
    }
    return MatchBundle(
      scores: scoreListings(
        rules: _rules,
        pref: wish,
        seekerId: person.userId,
        city: person.city,
        listings: _homes,
      ),
    );
  }

  @override
  Future<MatchBundle> listMateMatches() async {
    final wish = _mateWish;
    final person = _matePerson;
    if (wish == null || person == null) {
      return const MatchBundle(scores: []);
    }
    return MatchBundle(
      scores: scoreMates(
        rules: _rules,
        pref: wish,
        seeker: person,
        people: _mates,
      ),
    );
  }

  @override
  Future<MatchBundle> listTenantMatches() async {
    final scores = <Scored>[];
    for (final listing in _ownerListings) {
      final pref = listing.ownerPref;
      if (listing.kind != 'owner' ||
          !listing.accurateMatching ||
          pref == null) {
        continue;
      }
      scores.addAll(
        scoreTenants(
          rules: _rules,
          pref: pref,
          ownerId: listing.userId,
          city: listing.city,
          tenants: _seekers,
        ),
      );
    }
    scores.sort((a, b) => b.score.compareTo(a.score));
    return MatchBundle(scores: scores);
  }

  @override
  Future<void> sendOtp(String phoneE164) async {
    if (phoneE164 != testPhoneE164) {
      throw GateFailure(disconnectedOtpMessage);
    }
  }

  @override
  Future<String> verifyOtp(String phoneE164, String code) async {
    if (code == '000000') {
      throw GateFailure(devCodeRefusedMessage);
    }
    if (phoneE164 == testPhoneE164 && code == testOtpCode) {
      return 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1';
    }
    throw GateFailure(incorrectOtpMessage);
  }

  @override
  Future<void> saveUser(SessionUser user) async {}

  @override
  Future<void> saveFlats(FlatsPerson person, FlatsWish wish) async {}

  @override
  Future<void> saveMate(MatePerson person, MateWish wish) async {}

  @override
  Future<void> saveListing(HomeListing listing) async {}

  @override
  Future<void> saveSwipe(SwipeRecord swipe) async {}

  @override
  Future<void> saveChat(ChatRecord chat) async {}
}

class SupabaseGateway implements HomiziGateway {
  SupabaseGateway(this.client);

  final SupabaseClient client;

  @override
  bool get connected => true;

  @override
  Future<void> sendOtp(String phoneE164) async {
    try {
      await client.auth.signInWithOtp(phone: phoneE164);
    } on AuthException catch (error) {
      throw GateFailure(mapAuthMessage(error.message, code: error.code));
    } on Object {
      throw GateFailure(
        'The connection dropped. Check your network and try again.',
      );
    }
  }

  @override
  void stageSample({
    List<Rule> rules = const [],
    FlatsWish? flatsWish,
    FlatsPerson? flatsPerson,
    MateWish? mateWish,
    MatePerson? matePerson,
    List<HomeListing> homes = const [],
    List<MatePerson> mates = const [],
    List<FlatsPerson> seekers = const [],
    List<HomeListing> ownerListings = const [],
  }) {}

  @override
  Future<SessionUser?> restoreUser() async {
    final id = client.auth.currentSession?.user.id;
    if (id == null || id.isEmpty) {
      return null;
    }
    try {
      final row = await client
          .from('users')
          .select('full_name, email, phone, profile_photo, role')
          .eq('user_id', id)
          .maybeSingle();
      if (row == null) {
        return null;
      }
      return SessionUser(
        id: id,
        name: row['full_name']?.toString() ?? '',
        email: row['email']?.toString() ?? '',
        phone: row['phone']?.toString() ?? '',
        photo: row['profile_photo']?.toString(),
        role: row['role']?.toString(),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<MatchBundle> listFlatMatches() {
    return _bundle(() => client.rpc('list_flat_matches'));
  }

  @override
  Future<MatchBundle> listMateMatches() {
    return _bundle(() => client.rpc('list_flatmate_matches'));
  }

  @override
  Future<MatchBundle> listTenantMatches() {
    return _bundle(() => client.rpc('list_tenant_matches'));
  }

  @override
  Future<String> verifyOtp(String phoneE164, String code) async {
    if (code == '000000') {
      throw GateFailure(devCodeRefusedMessage);
    }
    try {
      final response = await client.auth.verifyOTP(
        phone: phoneE164,
        token: code,
        type: OtpType.sms,
      );
      final id = response.user?.id;
      if (id == null || id.isEmpty) {
        throw GateFailure(incorrectOtpMessage);
      }
      return id;
    } on AuthException catch (error) {
      throw GateFailure(mapAuthMessage(error.message, code: error.code));
    } on GateFailure {
      rethrow;
    } on Object {
      throw GateFailure(
        'The connection dropped. Check your network and try again.',
      );
    }
  }

  @override
  Future<void> saveUser(SessionUser user) async {
    await _guard(() async {
      await client.from('users').upsert({
        'user_id': user.id,
        'full_name': user.name,
        'email': user.email,
        'phone': user.phone,
        'profile_photo': user.photo,
        'role': user.role,
      });
    });
  }

  @override
  Future<void> saveFlats(FlatsPerson person, FlatsWish wish) async {
    await _guard(() async {
      final profile = await client
          .from('tenant_flats_profiles')
          .upsert({
            'user_id': person.userId,
            'dob': person.dob == null ? null : _date(person.dob!),
            'city': person.city,
            'languages': person.languages,
            'tenant_type': person.tenantType,
            'office_address': person.office,
            'smoker': person.smoker,
            'drinker': person.drinker,
            'wake_type': person.wake,
            'food': person.food,
            'pets': person.pets,
            'cooking': person.cooking,
            'auto_post_seeker': person.autoPost,
          }, onConflict: 'user_id')
          .select('tenant_flats_id')
          .single();
      await client.from('tenant_flats_prefs').upsert({
        'tenant_flats_id': profile['tenant_flats_id'],
        'user_id': person.userId,
        'pref_areas': wish.areas,
        'pref_listing_type': wish.types,
        'pref_bhk': wish.bhks,
        'pref_occupancy_type': wish.occupancy,
        'pref_furnishing': wish.furnishing,
        'pref_amenities': wish.amenities,
        'pref_max_budget': wish.maxBudget,
        'pref_move_in_month': wish.moveIn == null ? null : _date(wish.moveIn!),
        'pref_commute_from': wish.commuteFrom,
        'pref_max_commute_min': wish.maxCommute,
        'pref_parking': wish.parking,
        'pref_pets': wish.pets,
        'pref_food': wish.food,
      }, onConflict: 'tenant_flats_id');
    });
  }

  @override
  Future<void> saveMate(MatePerson person, MateWish wish) async {
    await _guard(() async {
      final profile = await client
          .from('tenant_flatmate_profiles')
          .upsert({
            'user_id': person.userId,
            'gender': person.gender,
            'food': person.food,
            'smoking': person.smoking,
            'drinking': person.drinking,
            'cleanliness': person.cleanliness,
            'cooking': person.cooking,
            'pets': person.pets,
            'office_address': person.office,
            'move_in_month': person.moveIn == null
                ? null
                : _date(person.moveIn!),
            'max_budget': person.maxBudget,
            'auto_post_profile': person.autoPost,
          }, onConflict: 'user_id')
          .select('flatmate_id')
          .single();
      await client.from('tenant_flatmate_prefs').upsert({
        'flatmate_id': profile['flatmate_id'],
        'user_id': person.userId,
        'pref_roommate_gender': wish.gender,
        'pref_food': wish.food,
        'pref_smoking': wish.smoking,
        'pref_drinking': wish.drinking,
        'pref_cleanliness': wish.cleanliness,
        'pref_cooking': wish.cooking,
        'pref_pets': wish.pets,
        'pref_move_in_flexible': wish.moveFlexible,
        'pref_max_commute_min': wish.maxCommute,
        'pref_max_budget': wish.maxBudget,
      }, onConflict: 'flatmate_id');
    });
  }

  @override
  Future<void> saveListing(HomeListing listing) async {
    await _guard(() async {
      if (listing.kind == 'owner') {
        await client.from('owner_listings').insert({
          'owner_listing_id': listing.id,
          'user_id': listing.userId,
          'living_there': listing.livingThere,
          'listing_type': listing.listingType,
          'building_name': listing.buildingName,
          'society_name': listing.societyName,
          'area': listing.area,
          'landmark': listing.landmark,
          'pincode': listing.pincode,
          'possession': listing.possession == null
              ? null
              : _date(listing.possession!),
          'bhk': listing.bhk,
          'rent': listing.rent,
          'deposit': listing.deposit,
          'maintenance': listing.maintenance,
          'furniture': listing.furniture,
          'amenities': listing.amenities,
          'parking': listing.parking,
          'nearby_places': listing.nearby,
          'photos': listing.photos,
          'consent_accepted': listing.consent,
          'title': listing.title,
          'status': listing.status,
          'accurate_matching': listing.accurateMatching,
        });
        final pref = listing.ownerPref;
        if (pref != null) {
          await client.from('owner_prefs').insert({
            'owner_listing_id': listing.id,
            'user_id': listing.userId,
            'pref_looking_for': pref.lookingFor,
            'pref_smoker_allowed': pref.smokerAllowed,
            'pref_drinker_allowed': pref.drinkerAllowed,
            'pref_late_coming_allowed': pref.lateAllowed,
          });
        }
      } else if (listing.kind == 'broker') {
        await client.from('broker_listings').insert({
          'broker_listing_id': listing.id,
          'user_id': listing.userId,
          'someone_leaving': listing.someoneLeaving,
          'persons_leaving': listing.personsLeaving,
          'persons_required': listing.personsRequired,
          'listing_type': listing.listingType,
          'building_name': listing.buildingName,
          'society_name': listing.societyName,
          'area': listing.area,
          'landmark': listing.landmark,
          'pincode': listing.pincode,
          'possession': listing.possession == null
              ? null
              : _date(listing.possession!),
          'bhk': listing.bhk,
          'rent': listing.rent,
          'deposit': listing.deposit,
          'maintenance': listing.maintenance,
          'furniture': listing.furniture,
          'amenities': listing.amenities,
          'parking': listing.parking,
          'nearby_places': listing.nearby,
          'photos': listing.photos,
          'consent_accepted': listing.consent,
          'title': listing.title,
          'status': listing.status,
          'brokerage': listing.brokerage,
          'per_person_rent': listing.perPerson,
        });
      } else {
        await client.from('pg_listings').insert({
          'pg_id': listing.id,
          'user_id': listing.userId,
          'pg_name': listing.pgName ?? listing.title,
          'area': listing.area,
          'landmark': listing.landmark,
          'pincode': listing.pincode,
          'sharing_single': listing.shareSingle,
          'single_rent': listing.singleRent,
          'single_deposit': listing.singleDeposit,
          'single_maintenance': listing.singleMaintenance,
          'sharing_double': listing.shareDouble,
          'double_rent': listing.doubleRent,
          'double_deposit': listing.doubleDeposit,
          'double_maintenance': listing.doubleMaintenance,
          'sharing_triple': listing.shareTriple,
          'triple_rent': listing.tripleRent,
          'triple_deposit': listing.tripleDeposit,
          'triple_maintenance': listing.tripleMaintenance,
          'furniture': listing.furniture,
          'amenities': listing.amenities,
          'parking': listing.parking,
          'nearby_places': listing.nearby,
          'photos': listing.photos,
          'status': listing.status,
        });
      }
    });
  }

  @override
  Future<void> saveSwipe(SwipeRecord swipe) async {
    await _guard(() async {
      await client.from('swipes').insert({
        'swipe_id': swipe.id,
        'user_id': swipe.userId,
        'listing_id': swipe.listingId,
        'listing_kind': swipe.listingKind,
        'target_user_id': swipe.targetUserId,
        'action': swipe.action,
        'via': swipe.via,
      });
    });
  }

  @override
  Future<void> saveChat(ChatRecord chat) async {
    await _guard(() async {
      await client.from('chats').insert({
        'chat_id': chat.id,
        'from_user_id': chat.fromId,
        'to_user_id': chat.toId,
        'listing_id': chat.listingId,
        'listing_kind': chat.listingKind,
        'first_message': chat.firstMessage,
      });
    });
  }

  Future<MatchBundle> _bundle(Future<dynamic> Function() body) async {
    try {
      return parseMatchBundle(await body());
    } on PostgrestException catch (error) {
      throw GateFailure(
        error.message.isEmpty
            ? 'Matches could not be loaded. Please try again.'
            : 'Matches could not be loaded. ${error.message}',
      );
    } on Object {
      throw GateFailure(
        'The connection dropped. Check your network and try again.',
      );
    }
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on PostgrestException catch (error) {
      throw GateFailure(
        error.message.isEmpty
            ? 'That did not save. Please try again.'
            : 'That did not save. ${error.message}',
      );
    } on Object {
      throw GateFailure(
        'The connection dropped. Check your network and try again.',
      );
    }
  }
}

String mapAuthMessage(String message, {String? code}) {
  final token = '${code ?? ''} $message'.toLowerCase();
  if (token.contains('otp_expired') || token.contains('expired')) {
    return 'That code has expired. Request a new one. Check the 6 digits from the latest message.';
  }
  if (token.contains('phone_provider_disabled') ||
      token.contains('unsupported phone provider') ||
      token.contains('phone_provider') ||
      token.contains('signups not allowed') ||
      (token.contains('provider') && token.contains('disabled'))) {
    return phoneProviderOffMessage;
  }
  if (token.contains('over_sms_send_rate_limit') ||
      token.contains('rate') ||
      token.contains('too many')) {
    return 'Too many text messages were requested. Please wait a minute and try again.';
  }
  if (token.contains('sms_send_failed')) {
    return smsSendFailedMessage;
  }
  if (token.contains('invalid') ||
      token.contains('token') ||
      token.contains('otp')) {
    return incorrectOtpMessage;
  }
  return 'That did not work. Please try again.';
}

MatchBundle parseMatchBundle(dynamic raw) {
  final scores = <Scored>[];
  final homes = <HomeListing>[];
  final mates = <MatePerson>[];
  final seekers = <FlatsPerson>[];
  for (final item in _asList(raw)) {
    final map = _asMap(item);
    scores.add(
      Scored(
        matchedUserId: map['matched_user_id']?.toString() ?? '',
        matchedName: map['matched_name']?.toString() ?? '',
        listingId: map['listing_id']?.toString(),
        listingKind: map['listing_kind']?.toString(),
        matchType: map['match_type']?.toString() ?? 'flat',
        score: (map['score'] as num?)?.round() ?? 0,
        matchedOn: [
          for (final name in _asList(map['matched_on'])) name.toString(),
        ],
        fits: [
          for (final row in _asList(map['fits']))
            FitRow(
              column: _asMap(row)['column']?.toString() ?? '',
              label: _asMap(row)['label']?.toString() ?? '',
              ok: _asMap(row)['ok'] == true,
              weight: (_asMap(row)['weight'] as num?)?.round() ?? 0,
              detail: _asMap(row)['detail']?.toString() ?? '',
            ),
        ],
      ),
    );
    if (map['home'] != null) {
      homes.add(_homeFrom(_asMap(map['home'])));
    }
    if (map['mate'] != null) {
      mates.add(_mateFrom(_asMap(map['mate'])));
    }
    if (map['seeker'] != null) {
      seekers.add(_seekerFrom(_asMap(map['seeker'])));
    }
  }
  return MatchBundle(
    scores: scores,
    homes: homes,
    mates: mates,
    seekers: seekers,
  );
}

HomeListing _homeFrom(Map<String, dynamic> json) {
  return HomeListing(
    id: json['id']?.toString() ?? '',
    userId: json['user_id']?.toString() ?? '',
    ownerName: json['owner_name']?.toString() ?? 'HOMIZI',
    kind: json['kind']?.toString() ?? 'owner',
    listingType: json['listing_type']?.toString() ?? 'full_flat',
    title: json['title']?.toString() ?? '',
    area: json['area']?.toString() ?? '',
    landmark: json['landmark']?.toString() ?? '',
    pincode: json['pincode']?.toString().trim() ?? '',
    furniture: _strings(json['furniture']),
    amenities: _strings(json['amenities']),
    nearby: _stringMap(json['nearby']),
    photos: _strings(json['photos']),
    buildingName: json['building_name']?.toString(),
    societyName: json['society_name']?.toString(),
    possession: _day(json['possession']),
    bhk: json['bhk']?.toString(),
    rent: _num(json['rent']),
    deposit: _num(json['deposit']),
    maintenance: _num(json['maintenance']),
    parking: json['parking']?.toString(),
    consent: json['consent'] == true,
    status: json['status']?.toString() ?? 'published',
    city: json['city']?.toString() ?? 'Ahmedabad',
    livingThere: json['living_there'] is bool
        ? json['living_there'] as bool
        : null,
    personsRequired: (json['persons_required'] as num?)?.toInt(),
    brokerage: _num(json['brokerage']),
    perPerson: json['per_person'] == true,
    pgName: json['pg_name']?.toString(),
    shareSingle: json['share_single'] == true,
    singleRent: _num(json['single_rent']),
    shareDouble: json['share_double'] == true,
    doubleRent: _num(json['double_rent']),
    shareTriple: json['share_triple'] == true,
    tripleRent: _num(json['triple_rent']),
  );
}

MatePerson _mateFrom(Map<String, dynamic> json) {
  return MatePerson(
    userId: json['user_id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    office: json['office']?.toString() ?? '',
    city: json['city']?.toString() ?? 'Ahmedabad',
    photo: json['photo']?.toString(),
    gender: json['gender']?.toString(),
    food: json['food']?.toString(),
    smoking: json['smoking']?.toString(),
    drinking: json['drinking']?.toString(),
    cleanliness: json['cleanliness']?.toString(),
    cooking: json['cooking']?.toString(),
    pets: json['pets'] is bool ? json['pets'] as bool : null,
    moveIn: _day(json['move_in']),
    maxBudget: _num(json['max_budget']),
    autoPost: json['auto_post'] != false,
  );
}

FlatsPerson _seekerFrom(Map<String, dynamic> json) {
  return FlatsPerson(
    userId: json['user_id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    city: json['city']?.toString() ?? 'Ahmedabad',
    office: json['office']?.toString() ?? '',
    dob: _day(json['dob']),
    languages: _strings(json['languages']),
    tenantType: json['tenant_type']?.toString(),
    smoker: json['smoker'] is bool ? json['smoker'] as bool : null,
    drinker: json['drinker'] is bool ? json['drinker'] as bool : null,
    wake: json['wake']?.toString(),
    food: json['food']?.toString(),
    pets: json['pets'] is bool ? json['pets'] as bool : null,
    cooking: json['cooking'] is bool ? json['cooking'] as bool : null,
    autoPost: json['auto_post'] != false,
  );
}

List<dynamic> _asList(dynamic value) {
  if (value is List) {
    return value;
  }
  if (value is String && value.isNotEmpty) {
    final decoded = jsonDecode(value);
    if (decoded is List) {
      return decoded;
    }
  }
  return const [];
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return const {};
}

List<String> _strings(dynamic value) {
  return [for (final item in _asList(value)) item.toString()];
}

Map<String, String> _stringMap(dynamic value) {
  final map = _asMap(value);
  return map.map((key, item) => MapEntry(key, item?.toString() ?? ''));
}

double? _num(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  return null;
}

DateTime? _day(dynamic value) {
  if (value == null) {
    return null;
  }
  return DateTime.tryParse(value.toString());
}

String _date(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}
