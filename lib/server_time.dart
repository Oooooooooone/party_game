int serverOffsetMs = 0;

DateTime serverNow() {
  return DateTime.now().add(Duration(milliseconds: serverOffsetMs));
}
