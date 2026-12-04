import 'package:material_ui/material_ui.dart';
import 'package:homizi/data/catalog.dart';
import 'package:homizi/format.dart';
import 'package:homizi/models/records.dart';
import 'package:homizi/theme/homizi_colors.dart';

class PropertyCard extends StatefulWidget {
  const PropertyCard({
    required this.listing,
    required this.score,
    required this.onOpen,
    required this.onSkip,
    required this.onInterested,
    required this.onSave,
    super.key,
  });

  final HomeListing listing;
  final Scored? score;
  final VoidCallback onOpen;
  final VoidCallback onSkip;
  final VoidCallback onInterested;
  final VoidCallback onSave;

  @override
  State<PropertyCard> createState() => _PropertyCardState();
}

class _PropertyCardState extends State<PropertyCard> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final score = widget.score;
    final rent = listing.rentFor(null) ?? listing.rent;
    return GestureDetector(
      key: Key('property-card-${listing.id}'),
      onTap: widget.onOpen,
      onHorizontalDragUpdate: (details) =>
          setState(() => _dx += details.delta.dx),
      onHorizontalDragEnd: (details) {
        final go = _dx.abs() > 72 || details.primaryVelocity!.abs() > 400;
        final right = _dx > 0;
        setState(() => _dx = 0);
        if (!go) return;
        if (right) {
          widget.onInterested();
        } else {
          widget.onSkip();
        }
      },
      child: Transform.translate(
        offset: Offset(_dx, 0),
        child: Container(
          height: 460,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: HomiziColors.ink,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: HomiziColors.shadow,
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (listing.cover != null)
                Image(image: AssetImage(listing.cover!), fit: BoxFit.cover)
              else
                const ColoredBox(color: HomiziColors.ink),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [HomiziColors.clear, HomiziColors.scrim],
                    stops: [0.45, 1],
                  ),
                ),
              ),
              if (listing.cover == null)
                Center(
                  child: Text(
                    listing.photos.isEmpty ? 'Home' : listing.photos.first,
                    style: const TextStyle(
                      color: HomiziColors.whiteSoft,
                      fontFamily: 'PlusJakartaSans',
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                ),
              Positioned(
                top: 16,
                left: 16,
                child: _Pill(
                  key: const Key('match-score'),
                  text: '${score?.score ?? 0}% match',
                  filled: true,
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: TextButton(
                  key: const Key('save-button'),
                  style: TextButton.styleFrom(
                    backgroundColor: HomiziColors.white,
                    foregroundColor: HomiziColors.ink,
                  ),
                  onPressed: widget.onSave,
                  child: const Text(
                    '♡ Save',
                    style: TextStyle(
                      color: HomiziColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rent == null
                                ? 'Rent not listed'
                                : '${inr(rent)} / month',
                            style: const TextStyle(
                              color: HomiziColors.white,
                              fontFamily: 'PlusJakartaSans',
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                            ),
                          ),
                          Text(
                            [
                              if (listing.bhk != null) bhkLabel(listing.bhk),
                              listing.area,
                            ].join(' · '),
                            style: const TextStyle(
                              color: HomiziColors.whiteSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        score?.plusLine ?? '',
                        key: const Key('plus-signs'),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: HomiziColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoommateCard extends StatelessWidget {
  const RoommateCard({
    required this.name,
    required this.photo,
    required this.score,
    required this.line,
    required this.onOpen,
    required this.onLike,
    required this.onMessage,
    super.key,
  });

  final String name;
  final String? photo;
  final Scored? score;
  final String line;
  final VoidCallback onOpen;
  final VoidCallback onLike;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('roommate-card-$name'),
      onTap: onOpen,
      child: Container(
        height: 460,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: HomiziColors.ink,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (portraitAsset(photo) != null)
              Image(image: AssetImage(portraitAsset(photo)!), fit: BoxFit.cover)
            else
              const ColoredBox(color: HomiziColors.ink),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [HomiziColors.clear, HomiziColors.scrim],
                  stops: [0.35, 1],
                ),
              ),
            ),
            Center(
              child: Text(
                portraitAsset(photo) == null ? sampleInitial(photo, name) : '',
                style: const TextStyle(
                  color: HomiziColors.white,
                  fontSize: 96,
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [HomiziColors.clear, HomiziColors.scrim],
                  stops: [0.4, 1],
                ),
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              child: _Pill(
                key: const Key('match-score'),
                text: '${score?.score ?? 0}% match',
                filled: true,
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: TextButton(
                key: const Key('like-button'),
                style: TextButton.styleFrom(
                  backgroundColor: HomiziColors.white,
                  foregroundColor: HomiziColors.ink,
                ),
                onPressed: onLike,
                child: const Text(
                  '♥ Like',
                  style: TextStyle(
                    color: HomiziColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      line,
                      key: const Key('roommate-line'),
                      style: const TextStyle(
                        color: HomiziColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('message-button'),
                    onPressed: onMessage,
                    child: const Text(
                      '✉ Message',
                      style: TextStyle(
                        color: HomiziColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.filled, super.key});

  final String text;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? HomiziColors.white : HomiziColors.orangeWash,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          text,
          style: const TextStyle(
            color: HomiziColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    required this.name,
    this.photo,
    this.radius = 36,
    super.key,
  });

  final String name;
  final String? photo;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HomiziColors.orangeWash,
        border: Border.all(color: HomiziColors.orange, width: 3),
      ),
      child: portraitAsset(photo) == null
          ? Text(
              sampleInitial(photo, name),
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontWeight: FontWeight.w800,
                fontSize: 22,
                color: HomiziColors.ink,
              ),
            )
          : ClipOval(
              child: Image(
                image: AssetImage(portraitAsset(photo)!),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
              ),
            ),
    );
  }
}
