import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

/// 14 — Photos. "Add photos" opens the system photo picker; no custom
/// picker UI. 3-column grid, square thumbnails, 2px gutters.
class PhotosTab extends StatelessWidget {
  const PhotosTab({super.key, required this.trip});
  final Trip trip;

  Future<void> _addPhotos(BuildContext context) async {
    final state = AppScope.of(context);
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isNotEmpty) {
      state.addPhotos(trip, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Column(
      children: [
        Tappable(
          onTap: () => _addPhotos(context),
          child: Container(
            margin: const EdgeInsets.fromLTRB(24, 16, 24, 12),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(border: Border.all(color: c.ink)),
            alignment: Alignment.center,
            child: Text(
              'Add photos',
              style: TlbType.sans(size: 15, weight: FontWeight.w600, color: c.ink),
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemCount: trip.photos.length,
            itemBuilder: (context, i) => _thumb(context, trip.photos[i]),
          ),
        ),
      ],
    );
  }

  Widget _thumb(BuildContext context, TripPhoto photo) {
    final file = photo.file;
    if (file == null) {
      return StripedTile(label: photo.placeholderLabel);
    }
    final image = kIsWeb
        ? Image.network(file.path, fit: BoxFit.cover)
        : Image.file(File(file.path), fit: BoxFit.cover);
    return SizedBox.expand(child: image);
  }
}
