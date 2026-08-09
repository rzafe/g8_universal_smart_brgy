import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/datasources/delete_account_remote_datasource.dart';
import 'delete_account_state.dart';

class DeleteAccountCubit extends Cubit<DeleteAccountState> {
  final DeleteAccountRemoteDataSource _remote;

  DeleteAccountCubit(this._remote) : super(const DeleteAccountState());

  Future<void> submit({required String reason, String? otherReason}) async {
    emit(state.copyWith(status: DeleteAccountStatus.submitting));
    try {
      final res = await _remote.requestAccountDeletion(
        reason: reason,
        otherReason: otherReason,
      );
      if (res['status'] == true) {
        emit(state.copyWith(status: DeleteAccountStatus.submitted));
      } else {
        emit(state.copyWith(
          status: DeleteAccountStatus.error,
          errorMessage: res['message']?.toString() ?? 'Failed to delete account',
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: DeleteAccountStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }
}
