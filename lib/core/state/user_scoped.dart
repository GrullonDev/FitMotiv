/// State that belongs to the signed-in user and must be wiped on logout or
/// session expiry so the next user never sees it.
abstract interface class UserScoped {
  void resetForSignOut();
}
