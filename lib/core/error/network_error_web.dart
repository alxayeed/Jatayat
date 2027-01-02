bool isPlatformNetworkError(Object error) {
  final msg = error.toString().toLowerCase();
  return msg.contains('failed to fetch') ||
      msg.contains('networkerror') ||
      msg.contains('xmlhttprequest error') ||
      msg.contains('clientexception');
}
