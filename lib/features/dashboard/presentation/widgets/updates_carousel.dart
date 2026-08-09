import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../config/theme/app_colors.dart';
import '../../domain/entities/update_item.dart';

/// "Updates" banner carousel: a PageView of rounded banners with a peeking
/// next slide, plus animated dot indicators.
class UpdatesCarousel extends StatefulWidget {
  final List<UpdateItem> updates;

  const UpdatesCarousel({super.key, required this.updates});

  @override
  State<UpdatesCarousel> createState() => _UpdatesCarouselState();
}

class _UpdatesCarouselState extends State<UpdatesCarousel> {
  late final PageController _controller;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.updates.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          height: 110.h,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.updates.length,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (context, i) {
              final item = widget.updates[i];
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: _banner(item),
              );
            },
          ),
        ),
        SizedBox(height: 12.h),
        _dots(),
      ],
    );
  }

  Widget _banner(UpdateItem item) {
    final radius = BorderRadius.circular(16.r);
    return ClipRRect(
      borderRadius: radius,
      child: item.imageAsset != null
          ? Image.asset(item.imageAsset!, fit: BoxFit.cover)
          : Container(color: AppColors.grey200),
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.updates.length, (i) {
        final active = i == _current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: EdgeInsets.symmetric(horizontal: 3.w),
          width: active ? 18.w : 7.w,
          height: 7.w,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.grey300,
            borderRadius: BorderRadius.circular(4.r),
          ),
        );
      }),
    );
  }
}
