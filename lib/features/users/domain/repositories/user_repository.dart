import '../entities/user.dart';

/// Kontrak data untuk Manajemen Pengguna (CRUD akun login).
///
/// Backend (makromedia-backend):
///   GET    /users                      (DIREKTUR)
///   GET    /users/project-managers     (DIREKTUR/FINANCE/SALES/PROJECT_MANAGER)
///   GET    /users/production-team      (DIREKTUR/FINANCE/SALES/PROJECT_MANAGER)
///   POST   /users                      (DIREKTUR/FINANCE/SALES)  body: name,email,password,role
///   PATCH  /users/:id                  (DIREKTUR/FINANCE/SALES)  body: name?,role?,isActive?
abstract class UserRepository {
  Future<List<UserAccount>> fetchUsers();

  /// Daftar Project Manager aktif untuk dropdown/filter proyek.
  Future<List<UserAccount>> fetchProjectManagers();

  /// Daftar tim Produksi aktif untuk assign task & anggota proyek.
  Future<List<UserAccount>> fetchProductionTeam();

  Future<UserAccount> createUser(UserAccount user, {required String password});

  Future<UserAccount> updateUser(String id, UserAccount user);
}
