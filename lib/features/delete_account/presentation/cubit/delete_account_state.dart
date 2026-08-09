enum DeleteAccountStatus { idle, submitting, submitted, error }

class DeleteAccountState {
  final DeleteAccountStatus status;
  final String? errorMessage;

  const DeleteAccountState({
    this.status = DeleteAccountStatus.idle,
    this.errorMessage,
  });

  DeleteAccountState copyWith({
    DeleteAccountStatus? status,
    String? errorMessage,
  }) {
    return DeleteAccountState(
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }
}
