/// Who is using the till right now. Kept in memory only: closing the app signs
/// everyone out, which is what you want on a shared counter device.
class Session {
  const Session({required this.isManager, required this.name});

  final bool isManager;
  final String name;

  String get roleLabel => isManager ? 'مدير' : 'كاشير';
}
