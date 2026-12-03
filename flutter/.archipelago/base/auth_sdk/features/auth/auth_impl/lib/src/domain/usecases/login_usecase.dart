import 'dart:developer';

import 'package:auth_impl/src/data/models/login_result.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/presentation/auth_shell_page.dart'
    show AuthShellPage;
import 'package:core_infrastructure_api/core_infrastructure_api.dart';
import 'package:dependencies/di.dart';

/// Parameters for [LoginUseCase].
class const LoginParam({
  required final String email,
  required final String password,
});

/// Use case for user login.
///
/// Registered in auth's container while [AuthShellPage] is mounted.
@LazySingleton()
class const LoginUseCase({required super.repo})
    extends BaseUseCase<LoginResult, LoginParam, LoginRepository> {
  @override
  Future<Either<Failure, LoginResult>> call(LoginParam param) async {
    log('LoginUseCase.call() - email: ${param.email}', name: 'LoginUseCase');
    try {
      final result = await repo.login(param.email, param.password);
      log(
        'LoginUseCase.call() - token received: ${result.token}',
        name: 'LoginUseCase',
      );
      return Right(result);
    } catch (e, st) {
      log(
        'LoginUseCase.call() - error: $e',
        name: 'LoginUseCase',
        error: e,
        stackTrace: st,
      );
      return Left(Failure(message: e.toString()));
    }
  }
}
