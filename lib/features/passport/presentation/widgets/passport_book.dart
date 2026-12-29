import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/passport_stamp.dart';
import '../../domain/passport_stamp_builder.dart';
import 'passport_cover.dart';
import 'passport_stamp_page.dart';

class PassportBook extends ConsumerStatefulWidget {
  final List<PassportStamp> stamps;
  final bool isResolving;
  final int initialPage;

  const PassportBook({
    super.key,
    required this.stamps,
    this.isResolving = false,
    this.initialPage = 0,
  });

  @override
  ConsumerState<PassportBook> createState() => _PassportBookState();
}

class _PassportBookState extends ConsumerState<PassportBook> {
  late final PageController _controller;
  late int _page;

  @override
  void initState() {
    super.initState();
    final pages = paginatePassportStamps(widget.stamps);
    final maxPage = pages.length;
    _page = widget.initialPage.clamp(0, maxPage);
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = paginatePassportStamps(widget.stamps);
    final pageCount = 1 + pages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ref.tr('passport_title'), style: AppTextStyles.h2),
              const SizedBox(height: 4),
              Text(
                ref.tr('passport_subtitle'),
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: ScrollConfiguration(
              behavior: const _PassportPagerScrollBehavior(),
              child: PageView.builder(
                key: const ValueKey('passport-page-view'),
                controller: _controller,
                itemCount: pageCount,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return PassportCover(
                      countryCount: widget.stamps.length,
                      isEmpty: widget.stamps.isEmpty,
                      isResolving: widget.isResolving,
                    );
                  }
                  return PassportStampPage(
                    stamps: pages[index - 1],
                    pageNumber: index,
                    pageCount: pages.length,
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 96),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pageCount, (index) {
              final active = index == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 16 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFC6A15B)
                      : const Color(0xFFC6A15B).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(8),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

/// Lets desktop and web users drag the passport pager with a mouse.
///
/// Flutter's default scroll behavior ignores mouse drags, which left the
/// cover stuck on desktop. Touch swiping is unchanged.
class _PassportPagerScrollBehavior extends MaterialScrollBehavior {
  const _PassportPagerScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        ...super.dragDevices,
        PointerDeviceKind.mouse,
      };
}
