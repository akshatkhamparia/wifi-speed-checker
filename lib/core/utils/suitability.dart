import 'package:flutter/material.dart';

import '../../data/models/ratings.dart';
import '../constants/rating_config.dart';

enum SuitabilityUse {
  videoCalls('Video calls', Icons.videocam_outlined, RatingConfig.videoCall),
  remoteWork('Remote work', Icons.work_outline, RatingConfig.remoteWork),
  streaming('Streaming', Icons.play_circle_outline, RatingConfig.streaming),
  browsing('Browsing', Icons.public, RatingConfig.browsing);

  const SuitabilityUse(this.label, this.icon, this.threshold);
  final String label;
  final IconData icon;
  final SuitabilityThreshold threshold;
}

enum Suitability { suitable, limited, notSuitable, unknown }

/// Evaluates median venue metrics against [RatingConfig] thresholds.
/// A use is `unknown` when a metric it depends on is missing.
Suitability suitabilityFor(SuitabilityUse use, WifiMetrics m) {
  final t = use.threshold;
  final down = m.downloadMbps, up = m.uploadMbps, lat = m.latencyMs;
  if (down == null || up == null || lat == null) return Suitability.unknown;
  final jitter = m.jitterMs ?? 0, loss = m.packetLossPct ?? 0;

  final meets =
      down >= t.minDownload &&
      up >= t.minUpload &&
      lat <= t.maxLatency &&
      jitter <= t.maxJitter &&
      loss <= t.maxPacketLoss;
  if (meets) return Suitability.suitable;

  final nearly =
      down >= t.minDownload * 0.6 &&
      up >= t.minUpload * 0.6 &&
      lat <= t.maxLatency * 1.5 &&
      jitter <= t.maxJitter * 1.5 &&
      loss <= t.maxPacketLoss * 2;
  return nearly ? Suitability.limited : Suitability.notSuitable;
}
