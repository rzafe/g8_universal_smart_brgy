import 'package:equatable/equatable.dart';

/// A single slide in the dashboard "Updates" carousel.
///
/// [imageAsset] is optional — when null the carousel renders a grey
/// placeholder banner (matching the current mockup).
class UpdateItem extends Equatable {
  final String id;
  final String? title;
  final String? imageAsset;

  const UpdateItem({
    required this.id,
    this.title,
    this.imageAsset,
  });

  @override
  List<Object?> get props => [id, title, imageAsset];
}
