import 'package:equatable/equatable.dart';

/// Pastel tint applied to a request-document card. The actual colors are
/// resolved in the widget layer so the palette stays centralized in AppColors.
enum DocumentTint { peach, blue, pink, green }

/// A requestable document shown as a card under "Request Document".
class DocumentType extends Equatable {
  final String id;
  final String label;
  final DocumentTint tint;

  /// Path to the card's icon asset (see [AppAssets]).
  final String icon;

  const DocumentType({
    required this.id,
    required this.label,
    required this.tint,
    required this.icon,
  });

  @override
  List<Object?> get props => [id, label, tint, icon];
}
