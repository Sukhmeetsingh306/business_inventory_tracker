import 'package:flutter/foundation.dart';
import '../../api/model/login_model_api.dart';

class UserSession extends ValueNotifier<LoginModelApi?> {
  UserSession._() : super(null);

  static final UserSession instance = UserSession._();

  void setUser(LoginModelApi user) {
    value = user;
  }

  void clear() {
    value = null;
  }
}
