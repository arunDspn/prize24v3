import 'dart:developer';

import 'package:auth_impl/src/data/models/login_result.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/presentation/auth_shell_page.dart'
    show AuthShellPage;
import 'package:core_infrastructure_api/core_infrastructure_api.dart';
import 'package:dependencies/di.dart';

/// Parameters for [RegisterUseCase].
class const RegisterParam({
  required final String email,
  required final String password,
});

/// Use case for user registration.
///
/// Registered in auth's container while [AuthShellPage] is mounted.
@LazySingleton()
class const RegisterUseCase({required super.repo})
    extends BaseUseCase<LoginResult, RegisterParam, LoginRepository> {
  @override
  Future<Either<Failure, LoginResult>> call(RegisterParam param) async {
    log(
      'RegisterUseCase.call() - email: ${param.email}',
      name: 'RegisterUseCase',
    );
    try {
      final result = await repo.register(param.email, param.password);
      log(
        'RegisterUseCase.call() - token received: ${result.token}',
        name: 'RegisterUseCase',
      );
      return Right(result);
    } catch (e, st) {
      log(
        'RegisterUseCase.call() - error: $e',
        name: 'RegisterUseCase',
        error: e,
        stackTrace: st,
      );
      return Left(Failure(message: e.toString()));
    }
  }
}
