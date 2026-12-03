import 'dart:developer';

import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/presentation/auth_shell_page.dart'
    show AuthShellPage;
import 'package:core_infrastructure_api/core_infrastructure_api.dart';
import 'package:dependencies/di.dart';

/// Use case for permanently deleting the current user's account.
///
/// Registered in auth's container while [AuthShellPage] is mounted.
@LazySingleton()
class const DeleteAccountUseCase({required super.repo})
    extends BaseUseCaseNoParam<bool, LoginRepository> {
  @override
  Future<Either<Failure, bool>> call() async {
    log('DeleteAccountUseCase.call()', name: 'DeleteAccountUseCase');
    try {
      final result = await repo.deleteAccount();
      log(
        'DeleteAccountUseCase.call() - success: $result',
        name: 'DeleteAccountUseCase',
      );
      return Right(result);
    } catch (e, st) {
      log(
        'DeleteAccountUseCase.call() - error: $e',
        name: 'DeleteAccountUseCase',
        error: e,
        stackTrace: st,
      );
      return Left(Failure(message: e.toString()));
    }
  }
}
