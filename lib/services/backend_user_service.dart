import '../models/models.dart';
import 'services.dart';

extension BackendUserExtension on BackendService {
  Future<UserModel?> getUserData(String uid) async {
    try {
      return AuthService().getUserData(uid);
    } catch (_) {
      return null;
    }
  }

  Stream<UserModel?> watchUser(String uid) {
    return Stream<UserModel?>.fromFuture(getUserData(uid));
  }
}
