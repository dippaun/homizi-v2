import 'package:material_ui/material_ui.dart';
import 'package:homizi/data/places.dart';
import 'package:homizi/format.dart';
import 'package:homizi/models/records.dart';
import 'package:homizi/state/homizi_store.dart';
import 'package:homizi/theme/homizi_colors.dart';
import 'package:homizi/theme/homizi_theme.dart';
import 'package:homizi/ui/cards.dart';
import 'package:homizi/ui/chrome.dart';
import 'package:homizi/screens/auth_stage.dart';

class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final name = store.tabs[store.tab.clamp(0, store.tabs.length - 1)];
    return HomiziPage(
      title: name,
      footer: const RoleTabs(),
      children: [
        if (name == 'Home') const HomeTab(),
        if (name == 'Search') const SearchTab(),
        if (name == 'Roommates') const RoommateTab(),
        if (name == 'Chats') const ChatsTab(),
        if (name == 'Profile')
          ProfileBody(userId: store.user?.id ?? '', visitor: false),
        if (name == 'My Listings' || name == 'Listings' || name == 'My PG')
          const ListingsTab(),
        if (name == 'Matches') const MatchesTab(),
        if (name == 'Leads' || name == 'Enquiries') const LeadsTab(),
      ],
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final role = store.user?.role;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Homes for you in', style: homiziLabel),
        const Text('Ahmedabad', style: homiziTitle),
        const SizedBox(height: 12),
        if (role == 'tenant_flats')
          for (final match in store.visibleFlatMatches.take(3))
            _HomeRow(
              title:
                  store.listingById(match.listingId)?.title ??
                  match.matchedName,
              subtitle:
                  '${match.score}% match · ${store.listingById(match.listingId)?.area ?? ''}',
              onTap: () => store.openListing(match.listingId!),
            ),
        if (role == 'tenant_flatmate')
          for (final match in store.visibleMateMatches.take(3))
            _HomeRow(
              title: match.matchedName,
              subtitle: '${match.score}% match',
              onTap: () => store.openVisit(match.matchedUserId),
            ),
        if (role == 'owner' || role == 'broker' || role == 'pg_owner')
          for (final listing in store.myListings.take(3))
            _HomeRow(
              title: listing.title,
              subtitle: '${listing.area} · ${listing.status}',
              onTap: () => store.openListing(listing.id),
            ),
      ],
    );
  }
}

class _HomeRow extends StatelessWidget {
  const _HomeRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(subtitle, style: const TextStyle(color: HomiziColors.muted)),
          ],
        ),
      ),
    );
  }
}

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final flats = store.user?.role == 'tenant_flats';
    final matches = flats ? store.visibleFlatMatches : store.visibleMateMatches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkField(
          fieldKey: 'search-field',
          label: 'Search Navrangpura, Satellite, Bodakdev',
          onChanged: store.setSearch,
        ),
        ChoiceWrap(
          group: 'search-area',
          options: const ['Navrangpura', 'Satellite', 'Bodakdev', 'Paldi'],
          selected: store.searchArea == null ? const [] : [store.searchArea!],
          onTap: store.setSearchArea,
        ),
        const SizedBox(height: 12),
        if (matches.isEmpty)
          const EmptyNote(
            title: 'Nothing in this search',
            body: 'Try Navrangpura, Satellite, or Bodakdev. Same-city homes still show, even at 0%.',
          )
        else if (flats)
          PropertyCard(
            listing: store.listingById(matches.first.listingId!)!,
            score: matches.first,
            onOpen: () => store.openListing(matches.first.listingId!),
            onSkip: () {
              store.openedListing = store.listingById(matches.first.listingId);
              store.actOnListing('skip', via: 'swipe');
            },
            onInterested: () {
              store.openedListing = store.listingById(matches.first.listingId);
              store.openedScore = matches.first;
              store.actOnListing('interested', via: 'swipe');
            },
            onSave: () {
              store.openedListing = store.listingById(matches.first.listingId);
              store.actOnListing('save', via: 'button');
            },
          )
        else
          RoommateCard(
            name: matches.first.matchedName,
            photo: store.personPhoto(matches.first.matchedUserId),
            score: matches.first,
            line: _mateLine(store, matches.first),
            onOpen: () => store.openVisit(matches.first.matchedUserId),
            onLike: () =>
                store.likePerson(matches.first.matchedUserId, via: 'button'),
            onMessage: () => store.messagePerson(matches.first.matchedUserId),
          ),
      ],
    );
  }
}

class RoommateTab extends StatelessWidget {
  const RoommateTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final matches = store.visibleMateMatches;
    if (matches.isEmpty) {
      return const EmptyNote(
        title: 'No flatmates in your city yet',
        body: 'When someone in Ahmedabad posts a roommate profile, they show up here with a match %.',
      );
    }
    final match = matches.first;
    return RoommateCard(
      name: match.matchedName,
      photo: store.personPhoto(match.matchedUserId),
      score: match,
      line: _mateLine(store, match),
      onOpen: () => store.openVisit(match.matchedUserId),
      onLike: () => store.likePerson(match.matchedUserId, via: 'button'),
      onMessage: () => store.messagePerson(match.matchedUserId),
    );
  }
}

String _mateLine(HomiziStore store, Scored match) {
  final person = store.mateById(match.matchedUserId);
  if (person == null) return match.matchedName;
  final bits = [
    person.name,
    foodLabel(person.food),
    smokingLabel(person.smoking),
    cleanLabel(person.cleanliness),
    drinkingLabel(person.drinking),
    person.pets == true ? 'Pets' : 'No pets',
  ];
  return bits.join('  ·  ');
}

class ChatsTab extends StatelessWidget {
  const ChatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    if (store.chats.isEmpty) {
      return const EmptyNote(
        title: 'No messages yet',
        body: 'A chat starts with the first message. Say hello when a home or a flatmate fits.',
      );
    }
    return Column(
      children: [
        for (final chat in store.chats)
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chat.toName,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(chat.firstMessage),
              ],
            ),
          ),
      ],
    );
  }
}

class ListingsTab extends StatelessWidget {
  const ListingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final listing in store.myListings)
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text('${typeLabel(listing.listingType)} · ${listing.area}'),
                if (listing.rent != null) Text('${inr(listing.rent!)} / month'),
                if (listing.brokerage != null)
                  Text('Brokerage ${inr(listing.brokerage!)}'),
                Text(listing.status),
              ],
            ),
          ),
        PrimaryButton(
          label: 'What do you want to list?',
          buttonKey: 'list-another',
          onPressed: store.startAnotherListing,
        ),
      ],
    );
  }
}

class MatchesTab extends StatelessWidget {
  const MatchesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    if (store.ownerMatches.isEmpty) {
      return const EmptyNote(
        title: 'No tenents yet',
        body: 'People in the same city who posted a seeker profile show up here, even at 0%.',
      );
    }
    return Column(
      children: [
        for (final match in store.ownerMatches)
          SoftCard(
            child: InkWell(
              key: Key('match-${match.matchedUserId}'),
              onTap: () => store.openVisit(match.matchedUserId),
              child: Row(
                children: [
                  Expanded(child: Text(match.matchedName)),
                  Text('${match.score}% · ${match.band}'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class LeadsTab extends StatelessWidget {
  const LeadsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final mine = store.myListings.map((listing) => listing.id).toSet();
    final leads = store.swipes.where(
      (swipe) =>
          swipe.action == 'interested' &&
          swipe.listingId != null &&
          mine.contains(swipe.listingId),
    );
    if (leads.isEmpty) {
      return const Text(
        'When a tenent taps I am interested, they show up here.',
        key: Key('leads-empty'),
      );
    }
    return Column(
      children: [
        for (final lead in leads)
          SoftCard(
            child: Text('${store.personName(lead.userId)} · interested'),
          ),
      ],
    );
  }
}

class ProfileBody extends StatefulWidget {
  const ProfileBody({required this.userId, required this.visitor, super.key});

  final String userId;
  final bool visitor;

  @override
  State<ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<ProfileBody> {
  bool editing = true;

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final name = store.personName(widget.userId);
    final role = store.personRole(widget.userId);
    final mate = store.mateById(widget.userId);
    final flats = store.seekerById(widget.userId);
    final listings = store.listingsFor(widget.userId);
    final score = store.openedScore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: AvatarBadge(
            name: name,
            photo: store.personPhoto(widget.userId),
            radius: 42,
          ),
        ),
        const SizedBox(height: 8),
        Center(child: Text(name, style: homiziTitle)),
        Center(child: Text(roleLabel(role), style: homiziLabel)),
        if (!widget.visitor) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Edit',
                  buttonKey: 'profile-edit',
                  onPressed: () => setState(() => editing = true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PrimaryButton(
                  label: 'View',
                  buttonKey: 'profile-view',
                  onPressed: () => setState(() => editing = false),
                ),
              ),
            ],
          ),
        ],
        if (widget.visitor && score != null) ...[
          const SizedBox(height: 12),
          SoftCard(
            child: InkWell(
              key: const Key('open-fits'),
              onTap: store.openFits,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${score.score}%  HOMIZI fits · ${score.band}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  for (final row in score.fits.take(4))
                    Text('${row.ok ? '✓' : '✗'} ${row.detail} · ${row.weight}'),
                ],
              ),
            ),
          ),
        ],
        if (mate != null) _mateSections(mate, editing && !widget.visitor),
        if (flats != null) _flatsSections(flats, editing && !widget.visitor),
        if (listings.isNotEmpty) ...[
          const SectionLabel('My listings'),
          for (final listing in listings)
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.pgName ?? listing.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${listing.area} · ${listing.landmark} · ${listing.pincode}',
                  ),
                  if (listing.bhk != null) Text(bhkLabel(listing.bhk)),
                  if (listing.rent != null)
                    Text(
                      '${inr(listing.rent!)} / month · deposit ${listing.deposit == null ? '—' : inr(listing.deposit!)}',
                    ),
                  if (listing.shareSingle)
                    Text('Single ${inr(listing.singleRent ?? 0)}'),
                  if (listing.shareDouble)
                    Text('Double ${inr(listing.doubleRent ?? 0)}'),
                  if (listing.shareTriple)
                    Text('Triple ${inr(listing.tripleRent ?? 0)}'),
                  Text('Parking · ${parkingLabel(listing.parking)}'),
                  Text(listing.furniture.join(', ')),
                  Text(listing.amenities.join(', ')),
                  if (listing.brokerage != null)
                    Text('Brokerage ${inr(listing.brokerage!)}'),
                  if (listing.livingThere != null)
                    Text(
                      listing.livingThere!
                          ? 'Lives there'
                          : 'Does not live there',
                    ),
                  Text(listing.status),
                ],
              ),
            ),
        ],
        if (role == 'owner')
          for (final listing in listings)
            if (listing.ownerPref != null)
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preference of owner',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text('Looking for ${listing.ownerPref!.lookingFor}'),
                    Text(
                      'Smoker allowed · ${listing.ownerPref!.smokerAllowed == true ? 'Yes' : 'No'}',
                    ),
                    Text(
                      'Drinker allowed · ${listing.ownerPref!.drinkerAllowed == true ? 'Yes' : 'No'}',
                    ),
                    Text(
                      'Late coming allowed · ${listing.ownerPref!.lateAllowed == true ? 'Yes' : 'No'}',
                    ),
                  ],
                ),
              ),
        if (!widget.visitor) const AccountCard(visitor: false),
        if (widget.visitor) ...[
          const SizedBox(height: 8),
          const Text('Phone and email stay private.'),
          const SizedBox(height: 8),
          PrimaryButton(
            label: '✉ Message',
            buttonKey: 'visitor-message',
            onPressed: () => store.messagePerson(widget.userId),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: '♥ Like',
            buttonKey: 'visitor-like',
            onPressed: () => store.likePerson(widget.userId, via: 'button'),
          ),
        ] else
          const Text('Phone verified · email on file'),
      ],
    );
  }

  Widget _mateSections(MatePerson mate, bool editing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('About me'),
        Text('${genderLabel(mate.gender)} · ${mate.office}'),
        if (mate.moveIn != null) Text(monthLabel(mate.moveIn!)),
        if (mate.maxBudget != null) Text(inr(mate.maxBudget!)),
        Text(mate.autoPost ? 'Shown to roommate seekers' : 'Hidden'),
        const SectionLabel('My habits'),
        Text(
          '${foodLabel(mate.food)} · ${smokingLabel(mate.smoking)} · ${drinkingLabel(mate.drinking)}',
        ),
        Text('${cleanLabel(mate.cleanliness)} · ${cookLabel(mate.cooking)}'),
        Text(mate.pets == true ? 'Pets' : 'No pets'),
        const SectionLabel('Roommate I want'),
        Text(
          editing ? 'Opens the preferences you saved.' : 'Saved preferences',
        ),
      ],
    );
  }

  Widget _flatsSections(FlatsPerson flats, bool editing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('About you'),
        Text('${flats.city} · ${flats.languages.join(', ')}'),
        Text(flats.office),
        Text(flats.tenantType ?? ''),
        const SectionLabel('Habits'),
        Text('${foodLabel(flats.food)} · ${wakeLabel(flats.wake)}'),
        Text(
          'Smoker ${flats.smoker == true ? 'yes' : 'no'} · Drinker ${flats.drinker == true ? 'yes' : 'no'}',
        ),
        if (!editing) const Text('This is how visitors see you.'),
      ],
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final listing = store.openedListing;
    if (listing == null) {
      return const HomiziPage(
        title: 'Home',
        children: [Text('Missing listing')],
      );
    }
    final score = store.openedScore;
    final minutes = commuteMinutes(store.myFlats?.office ?? '', listing.area);
    return HomiziPage(
      title: listing.title,
      children: [
        Text(
          listing.photos.join(' · '),
          style: homiziTitle.copyWith(fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          listing.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        if (listing.rent != null) Text('${inr(listing.rent!)} / month'),
        if (listing.deposit != null) Text('Deposit ${inr(listing.deposit!)}'),
        if (listing.maintenance != null)
          Text('Maintenance ${inr(listing.maintenance!)}'),
        Text('${bhkLabel(listing.bhk)} · ${listing.area}'),
        if (listing.possession != null)
          Text('Possession ${monthLabel(listing.possession!)}'),
        const SectionLabel('Amenities'),
        Wrap(
          spacing: 8,
          children: [
            for (final amenity in listing.amenities)
              Chip(
                label: Text(amenity),
                backgroundColor: HomiziColors.orangeWash,
                labelStyle: const TextStyle(color: HomiziColors.ink),
              ),
          ],
        ),
        const SectionLabel('Other details'),
        Text('Parking · ${parkingLabel(listing.parking)}'),
        Text(
          listing.furniture.isEmpty
              ? 'Unfurnished'
              : 'Furniture · ${listing.furniture.join(', ')}',
        ),
        const SectionLabel('Office commute | Nearby'),
        Text(
          minutes == null
              ? 'Add an office address to see commute.'
              : '$minutes min from your office',
        ),
        Text(
          'Metro ${listing.nearby['metro'] ?? ''} · Bus ${listing.nearby['bus'] ?? ''}',
        ),
        Text(
          'Market ${listing.nearby['market'] ?? ''} · Hospital ${listing.nearby['hospital'] ?? ''} · School ${listing.nearby['school'] ?? ''}',
        ),
        const SectionLabel('HOMIZI fits'),
        InkWell(
          key: const Key('open-fits'),
          onTap: score == null ? null : store.openFits,
          child: Text(
            score == null ? 'No score yet' : '${score.score}% · ${score.band}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: HomiziColors.orange,
            ),
          ),
        ),
        if (score != null)
          for (final row in score.fits)
            Text('${row.ok ? '✓' : '✗'} ${row.detail}'),
        const SizedBox(height: 12),
        TextButton(
          key: const Key('open-lister'),
          onPressed: () => store.openVisit(listing.userId),
          child: Text(
            listing.ownerName,
            style: const TextStyle(
              color: HomiziColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: '♡ Save',
          buttonKey: 'detail-save',
          onPressed: () => store.actOnListing('save', via: 'button'),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: 'I am interested',
          buttonKey: 'detail-interested',
          onPressed: () => store.actOnListing('interested', via: 'button'),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: 'Skip',
          buttonKey: 'detail-skip',
          onPressed: () => store.actOnListing('skip', via: 'button'),
        ),
      ],
    );
  }
}

class FitsPage extends StatelessWidget {
  const FitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final score = HomiziScope.of(context).openedScore;
    if (score == null) {
      return const HomiziPage(
        title: 'HOMIZI fits',
        children: [Text('No score')],
      );
    }
    return HomiziPage(
      title: 'HOMIZI fits',
      children: [
        Text(
          '${score.score}%',
          key: const Key('fits-score'),
          style: homiziTitle.copyWith(fontSize: 42),
        ),
        Text(score.band, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final row in score.fits)
          SoftCard(
            child: Row(
              children: [
                Text(
                  row.ok ? '✓' : '✗',
                  style: TextStyle(
                    color: row.ok ? HomiziColors.success : HomiziColors.danger,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(row.detail)),
                Text('${row.weight}'),
              ],
            ),
          ),
      ],
    );
  }
}

class MessagePage extends StatelessWidget {
  const MessagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    return HomiziPage(
      title: 'Message',
      action: 'Send ➤',
      actionKey: 'send-message',
      onAction: store.sendDraft,
      children: [
        const FormError(),
        TextFormField(
          key: const Key('message-field'),
          initialValue: store.draftMessage,
          maxLines: 6,
          onChanged: store.editMessage,
          decoration: InputDecoration(
            filled: true,
            fillColor: HomiziColors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: HomiziColors.line),
            ),
          ),
        ),
      ],
    );
  }
}

class VisitPage extends StatelessWidget {
  const VisitPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = HomiziScope.of(context);
    final id = store.visitUserId;
    if (id == null) {
      return const HomiziPage(
        title: 'Profile',
        children: [Text('Missing profile')],
      );
    }
    return HomiziPage(
      title: store.personName(id),
      footer: const RoleTabs(),
      children: [ProfileBody(userId: id, visitor: true)],
    );
  }
}
