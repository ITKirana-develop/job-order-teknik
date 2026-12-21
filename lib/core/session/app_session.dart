
import 'user_model.dart';

class AppSession {
  AppSession._();

  static final AppSession instance = AppSession._();

  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  void setUser(UserModel user) {
    _currentUser = user;
  }

  void clear() {
    _currentUser = null;
  }
}
