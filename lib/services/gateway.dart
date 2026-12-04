import 'package:homizi/config/app_config.dart';
import 'package:homizi/models/records.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
}

class LocalGateway implements HomiziGateway {
  @override
  bool get connected => false;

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
      throw GateFailure(mapAuthMessage(error.message));
    } on Object {
      throw GateFailure('The connection dropped. Check your network and try again.');
    }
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
      throw GateFailure(mapAuthMessage(error.message));
    } on GateFailure {
      rethrow;
    } on Object {
      throw GateFailure('The connection dropped. Check your network and try again.');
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
            'move_in_month': person.moveIn == null ? null : _date(person.moveIn!),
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
      throw GateFailure('The connection dropped. Check your network and try again.');
    }
  }
}

String mapAuthMessage(String message) {
  final lower = message.toLowerCase();
  if (lower.contains('expired')) {
    return 'That code has expired. Request a new one. Check the 6 digits from the latest message.';
  }
  if (lower.contains('phone_provider') ||
      lower.contains('signups not allowed') ||
      (lower.contains('provider') && lower.contains('disabled'))) {
    return phoneProviderOffMessage;
  }
  if (lower.contains('rate') || lower.contains('too many')) {
    return 'Too many text messages were requested. Please wait a minute and try again.';
  }
  if (lower.contains('invalid') ||
      lower.contains('token') ||
      lower.contains('otp')) {
    return incorrectOtpMessage;
  }
  return 'That did not work. Please try again.';
}

String _date(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}
