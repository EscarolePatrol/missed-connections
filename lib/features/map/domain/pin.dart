import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum PinType {
  food,
  funny,
  milestone,
  travel,
  missedConnection,
  hiddenGem,
  general,
}

enum PinPrivacy {
  public,
  friends,
  private,
}

enum MapView {
  everyone,
  friends,
  justMe,
}

extension MapViewExtension on MapView {
  String get label {
    switch (this) {
      case MapView.everyone:
        return 'Everyone';
      case MapView.friends:
        return 'Friends';
      case MapView.justMe:
        return 'Just Me';
    }
  }
}

extension PinTypeExtension on PinType {
  String get label {
    switch (this) {
      case PinType.food:
        return 'Food Memory';
      case PinType.funny:
        return 'Funny Moment';
      case PinType.milestone:
        return 'Relationship Milestone';
      case PinType.travel:
        return 'Travel Memory';
      case PinType.missedConnection:
        return 'Missed Connection';
      case PinType.hiddenGem:
        return 'Hidden Gem';
      case PinType.general:
        return 'General Memory';
    }
  }

  PinPrivacy get defaultPrivacy {
    switch (this) {
      case PinType.food:
        return PinPrivacy.friends;
      case PinType.funny:
        return PinPrivacy.friends;
      case PinType.milestone:
        return PinPrivacy.private;
      case PinType.travel:
        return PinPrivacy.friends;
      case PinType.missedConnection:
        return PinPrivacy.public;
      case PinType.hiddenGem:
        return PinPrivacy.public;
      case PinType.general:
        return PinPrivacy.private;
    }
  }
}

class Pin extends Equatable {
  final String id;
  final String authorId;
  final PinType pinType;
  final PinPrivacy privacy;
  final String memoryText;
  final GeoPoint location;
  final String geohash;
  final String? locationTag;
  final String? locationTagId;
  final List<String> taggedFriendIds;
  final DateTime createdAt;
  final DateTime? editedAt;

  const Pin({
    required this.id,
    required this.authorId,
    required this.pinType,
    required this.privacy,
    required this.memoryText,
    required this.location,
    required this.geohash,
    this.locationTag,
    this.locationTagId,
    this.taggedFriendIds = const [],
    required this.createdAt,
    this.editedAt,
  });

  factory Pin.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;
    final geo = data['geo'] as Map<String, dynamic>?;

    return Pin(
      id: doc.id,
      authorId: data['authorId'] as String,
      pinType: PinType.values.firstWhere(
        (t) => t.name == (data['pinType'] as String?),
        orElse: () => PinType.general,
      ),
      privacy: PinPrivacy.values.firstWhere(
        (p) => p.name == (data['privacy'] as String?),
        orElse: () => PinPrivacy.public,
      ),
      memoryText: data['memoryText'] as String? ?? '',
      location: geo?['geopoint'] as GeoPoint? ?? const GeoPoint(0, 0),
      geohash: geo?['geohash'] as String? ?? '',
      locationTag: data['locationTag'] as String?,
      locationTagId: data['locationTagId'] as String?,
      taggedFriendIds: List<String>.from(data['taggedFriendIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'authorId': authorId,
      'pinType': pinType.name,
      'privacy': privacy.name,
      'memoryText': memoryText,
      'geo': {
        'geopoint': location,
        'geohash': geohash,
      },
      if (locationTag != null) 'locationTag': locationTag,
      if (locationTagId != null) 'locationTagId': locationTagId,
      'taggedFriendIds': taggedFriendIds,
      'createdAt': Timestamp.fromDate(createdAt),
      if (editedAt != null) 'editedAt': Timestamp.fromDate(editedAt!),
    };
  }

  @override
  List<Object?> get props => [
        id,
        authorId,
        pinType,
        privacy,
        memoryText,
        location,
        geohash,
        locationTag,
        locationTagId,
        taggedFriendIds,
        createdAt,
        editedAt,
      ];
}
