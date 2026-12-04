// Indian mobile helpers and rupee formatting. No colours here.

final RegExp _indianMobile = RegExp(r'^[6-9]\d{9}$');

String? indianMobileE164(String raw) {
  var digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    digits = digits.substring(2);
  } else if (digits.length == 11 && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  if (!_indianMobile.hasMatch(digits)) {
    return null;
  }
  return '+91$digits';
}

String maskPhone(String e164) {
  final digits = e164.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 6) {
    return e164;
  }
  final national = digits.startsWith('91') ? digits.substring(2) : digits;
  if (national.length != 10) {
    return e164;
  }
  return '+91 ${national.substring(0, 2)}••• ••${national.substring(8)}';
}

String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 0) {
    return email;
  }
  final name = email.substring(0, at);
  final host = email.substring(at);
  final head = name.substring(0, 1);
  return '$head•••$host';
}

String inr(num value) {
  final rounded = value.round().abs().toString();
  if (rounded.length <= 3) {
    return '₹$rounded';
  }
  final tail = rounded.substring(rounded.length - 3);
  var head = rounded.substring(0, rounded.length - 3);
  final parts = <String>[];
  while (head.length > 2) {
    parts.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) {
    parts.insert(0, head);
  }
  return '₹${parts.join(',')},$tail';
}

double? parseInr(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9.]'), '');
  if (digits.isEmpty) {
    return null;
  }
  return double.tryParse(digits);
}

String monthLabel(DateTime date) {
  const names = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${names[date.month - 1]} ${date.year}';
}

String isoDate(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

DateTime monthStart(int year, int month) => DateTime(year, month, 1);

String typeLabel(String type) {
  return switch (type) {
    'shared_room' => 'shared room',
    'full_flat' => 'full flat',
    'rowhouse' => 'row house',
    'bungalow' => 'bungalow',
    'pg' => 'PG',
    _ => type,
  };
}

String bhkLabel(String? bhk) => bhk == null || bhk.isEmpty ? '' : '$bhk BHK';

String parkingLabel(String? parking) {
  return switch (parking) {
    'none' => 'None',
    'bike' => 'Bike',
    'car' => 'Car',
    'both' => 'Both',
    _ => 'Not set',
  };
}

String foodLabel(String? food) {
  return switch (food) {
    'veg' => 'Veg',
    'eggetarian' => 'Eggetarian',
    'nonveg' => 'Nonveg',
    _ => 'Not set',
  };
}

String smokingLabel(String? value) {
  return switch (value) {
    'smoker' => 'Smoker',
    'non_smoker' => 'Non-smoker',
    'occasional' => 'Occasional smoker',
    _ => 'Not set',
  };
}

String drinkingLabel(String? value) {
  return switch (value) {
    'drinker' => 'Drinker',
    'non_drinker' => 'Non drinker',
    'occasional' => 'Occasional',
    _ => 'Not set',
  };
}

String cleanLabel(String? value) {
  return switch (value) {
    'mandatory' => 'Must keep clean',
    'allowed_if_messy' => 'Messy is allowed',
    _ => 'Not set',
  };
}

String cookLabel(String? value) {
  return switch (value) {
    'should_cook' => 'Should cook',
    'ok_hire_cook' => 'Hire a cook is fine',
    _ => 'Not set',
  };
}

String genderLabel(String? value) {
  return switch (value) {
    'male' => 'Male',
    'female' => 'Female',
    'prefer_not_to_say' => 'Prefer not to say',
    'both' => 'Male and female',
    _ => 'Not set',
  };
}

String wakeLabel(String? value) {
  return switch (value) {
    'early_awake' => 'Early awake',
    'night_owl' => 'Night owl',
    _ => 'Not set',
  };
}

String furnishingLabel(String? value) {
  return switch (value) {
    'furnished' => 'Furnished',
    'semi_furnished' => 'Semi furnished',
    'unfurnished' => 'Unfurnished',
    _ => 'Not set',
  };
}

String occupancyLabel(String? value) {
  return switch (value) {
    'single' => 'Single',
    'double' => 'Double',
    'triple' => 'Triple',
    'full_flat' => 'Full flat',
    _ => 'Not set',
  };
}

String roleLabel(String? role) {
  return switch (role) {
    'tenant_flats' => 'Tenent flats',
    'tenant_flatmate' => 'Tenent + flatemate',
    'owner' => 'Owner',
    'broker' => 'Broker',
    'pg_owner' => 'PG owner',
    _ => 'Before selecting a role',
  };
}

/// Verbatim property draft from the spec. Rent is already grouped, with ₹.
String propertyInterestMessage({
  required String name,
  required String? bhk,
  required String listingType,
  required String area,
  required String rent,
}) {
  final home = (bhk == null || bhk.isEmpty)
      ? typeLabel(listingType)
      : '${bhkLabel(bhk)} ${typeLabel(listingType)}';
  return 'Hello $name, I saw your $home in $area at $rent / month on HOMIZI. I am interested. Is it still available?';
}

String roommateInterestMessage(String name) {
  return 'Hello $name, I saw your profile on HOMIZI. I am interested.';
}
