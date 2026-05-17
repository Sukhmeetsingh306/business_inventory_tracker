import 'package:flutter/material.dart';

class SkeletonScreen extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final ScrollPhysics physics;
  final bool showHeader;
  final bool showTopSummary;
  final bool useShimmer;

  const SkeletonScreen({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsets.all(16),
    this.physics = const AlwaysScrollableScrollPhysics(),
    this.showHeader = false,
    this.showTopSummary = false,
    this.useShimmer = true,
  });

  @override
  Widget build(BuildContext context) {
    final list = ListView.builder(
      physics: physics,
      padding: padding,
      itemCount: itemCount + (showHeader ? 1 : 0) + (showTopSummary ? 1 : 0),
      itemBuilder: (_, index) {
        int adjustedIndex = index;

        if (showHeader) {
          if (index == 0) return const _SkeletonHeader();
          adjustedIndex--;
        }

        if (showTopSummary) {
          if (adjustedIndex == 0) return const _SkeletonSummaryCards();
          adjustedIndex--;
        }

        return const _SkeletonReturnCard();
      },
    );

    return useShimmer ? SkeletonShimmer(child: list) : list;
  }
}

class SkeletonShimmer extends StatefulWidget {
  final Widget child;

  const SkeletonShimmer({super.key, required this.child});

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  LinearGradient _gradient(bool isDark) {
    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: isDark
          ? const [
              Color(0xFF252525),
              Color(0xFF2F2F2F),
              Color(0xFF3A3A3A),
              Color(0xFF2F2F2F),
              Color(0xFF252525),
            ]
          : const [
              Color(0xFFE5E7EB),
              Color(0xFFEEF1F4),
              Color(0xFFF8FAFC),
              Color(0xFFEEF1F4),
              Color(0xFFE5E7EB),
            ],
      stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      transform: _SlidingGradientTransform(slidePercent: _controller.value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return _gradient(isDark).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;

  const _SlidingGradientTransform({required this.slidePercent});

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * (slidePercent * 2 - 1),
      0,
      0,
    );
  }
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final EdgeInsetsGeometry? margin;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2B2B2B) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _SkeletonHeader extends StatelessWidget {
  const _SkeletonHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF181818) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF262626) : Colors.grey.shade200,
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 170, height: 20, radius: 8),
          SizedBox(height: 10),
          SkeletonBox(width: 230, height: 14, radius: 8),
        ],
      ),
    );
  }
}

class _SkeletonSummaryCards extends StatelessWidget {
  const _SkeletonSummaryCards();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 600;

          if (isNarrow) {
            return const Column(
              children: [
                _SkeletonMiniStatCard(),
                SizedBox(height: 12),
                _SkeletonMiniStatCard(),
              ],
            );
          }

          return const Row(
            children: [
              Expanded(child: _SkeletonMiniStatCard()),
              SizedBox(width: 12),
              Expanded(child: _SkeletonMiniStatCard()),
            ],
          );
        },
      ),
    );
  }
}

class _SkeletonMiniStatCard extends StatelessWidget {
  const _SkeletonMiniStatCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF181818) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF262626) : Colors.grey.shade200,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 44, height: 44, radius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 74, height: 12, radius: 6),
                SizedBox(height: 8),
                SkeletonBox(width: 104, height: 18, radius: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonReturnCard extends StatelessWidget {
  const _SkeletonReturnCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF181818) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF262626) : Colors.grey.shade200,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          const SkeletonBox(width: 48, height: 48, radius: 12),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 16, radius: 8),
                SizedBox(height: 8),
                SkeletonBox(width: 92, height: 13, radius: 8),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              SkeletonBox(width: 70, height: 16, radius: 8),
              SizedBox(height: 8),
              SkeletonBox(width: 42, height: 12, radius: 8),
            ],
          ),
        ],
      ),
    );
  }
}

Widget buildDashboardSkeleton() {
  return LayoutBuilder(
    builder: (context, constraints) {
      final bool isLargeScreen = constraints.maxWidth > 970;

      if (isLargeScreen) {
        return Padding(
          padding: const EdgeInsets.all(18.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      /// Summary Skeleton
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 280,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.5,
                            ),
                        itemCount: 4,
                        itemBuilder: (_, __) {
                          return Container(
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      /// Quick Actions Skeleton
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 70,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 70,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              Container(
                width: 2,
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),

              Expanded(
                flex: 6,
                child: SizedBox(
                  height: MediaQuery.of(context).size.height,
                  child: const SkeletonScreen(
                    itemCount: 6,
                    showHeader: false,
                    showTopSummary: false,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          /// Summary Skeleton
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 280,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: 4,
            itemBuilder: (_, __) {
              return Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(12),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          /// Quick Actions Skeleton
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 600,
            child: const SkeletonScreen(
              itemCount: 6,
              showHeader: false,
              showTopSummary: false,
            ),
          ),
        ],
      );
    },
  );
}
