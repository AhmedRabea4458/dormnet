class TrafficSnapshot {
  final int downloadBytes;
  final int uploadBytes;
  final bool available;

  const TrafficSnapshot({
    required this.downloadBytes,
    required this.uploadBytes,
    required this.available,
  });
}

