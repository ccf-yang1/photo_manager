class TrashFlushResult {
  const TrashFlushResult({
    required this.ok,
    required this.count,
    this.cancelled = false,
    this.message,
  });

  final bool ok;
  final int count;
  final bool cancelled;
  final String? message;
}
