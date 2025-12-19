import 'package:flutter/material.dart';

class CameraOverlay extends StatelessWidget {
  const CameraOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Assume landscape
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        // Define overlay aspect ratio. TD-1/TD-2 roughly standard card size.
        // ID-1 (TD-1) is 85.60 × 53.98 mm -> ~1.58
        // We want a zone that covers the MRZ at the bottom, or just the whole card?
        // User asked for "MRZ Capture Zone".
        // MRZ is at the bottom of the card (TD-1) or bottom 2 lines (TD-2).
        // Let's frame a typical card area, and maybe highlight the MRZ area.

        final cardAspectRatio = 1.58;
        final margin = 32.0;
        final cardWidth = width - (margin * 2);
        final cardHeight = cardWidth / cardAspectRatio;

        // If card height is too big, constrain by height
        final maxCardHeight = height - (margin * 2);
        final finalCardHeight = cardHeight > maxCardHeight
            ? maxCardHeight
            : cardHeight;
        final finalCardWidth = cardHeight > maxCardHeight
            ? maxCardHeight * cardAspectRatio
            : cardWidth;

        return Stack(
          children: [
            // Darken outside
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.5),
                BlendMode.srcOut,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black,
                      backgroundBlendMode: BlendMode.dstOut,
                    ),
                  ),
                  Center(
                    child: Container(
                      width: finalCardWidth,
                      height: finalCardHeight,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Border guide
            Center(
              child: Container(
                width: finalCardWidth,
                height: finalCardHeight,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Highlight MRZ zone roughly (bottom 30%)
                    Container(
                      height: finalCardHeight * 0.35,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Colors.yellowAccent.withValues(alpha: 0.8),
                            width: 1,
                          ),
                        ),
                        color: Colors.yellowAccent.withValues(alpha: 0.1),
                      ),
                      child: const Center(
                        child: Text(
                          "Align MRZ Here",
                          style: TextStyle(
                            color: Colors.yellowAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
