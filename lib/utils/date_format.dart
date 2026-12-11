const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatPhotoDate(DateTime dt) {
  final int hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final String ampm = dt.hour < 12 ? 'AM' : 'PM';
  final String minute = dt.minute.toString().padLeft(2, '0');
  return '${_months[dt.month - 1]} ${dt.day}, ${dt.year}  ·  $hour:$minute $ampm';
}

String formatShortDate(DateTime dt) {
  return '${_months[dt.month - 1]} ${dt.day}, ${dt.year}';
}
