import 'package:console/app_exporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// State of the form of an alert (new or edited). It lives while the form is
/// open; the list of alerts takes the saved one from the bus
class AlertFormCubit extends Cubit<AlertFormState>
    with GlobalEventBusCommunication<AlertFormState> {
  final AuthCubit auth;
  final AlertsRepo repo;
  final String workspace;

  /// The alert being edited; null: a new one
  final String? alertId;

  AlertFormCubit({
    required this.auth,
    required this.repo,
    required this.workspace,
    this.alertId,
  }) : super(const AlertFormInitialState());

  /// Sends the test message with the form, before saving it
  Future<void> test(AlertFormModel draft) async {
    emit(const AlertFormTestingState());
    try {
      final send = await repo.testUnsaved(
        workspace: workspace,
        draft: draft,
        alertId: alertId,
        token: auth.auth?.accessToken,
      );
      emit(AlertFormTestedState(send));
    } on Exception catch (e) {
      _emitError(e, testing: true);
    }
  }

  Future<void> save(AlertFormModel draft) async {
    emit(const AlertFormProcessInProgressState());
    try {
      final alert = await repo.save(
        workspace: workspace,
        draft: draft,
        id: alertId,
        token: auth.auth?.accessToken,
      );
      emit(
        AlertFormProcessingOKState(
          alert,
          workspace: workspace,
          created: alertId == null,
        ),
      );
    } on Exception catch (e) {
      _emitError(e);
    }
  }

  /// A 422 goes to the fields; anything else to the whole form
  void _emitError(Exception e, {bool testing = false}) {
    final exception = ExceptionConverter.parse(e);
    if (exception.type == GlobalExceptionType.validation &&
        exception.data is List<ValidationError>) {
      emit(
        AlertFormValidationErrorState(
          (exception.data as List<ValidationError>).asFailedValidations(),
        ),
      );
    } else if (testing) {
      emit(AlertFormTestingErrorState(exception));
    } else {
      emit(AlertFormProcessingErrorState(exception));
    }
  }
}

/// Field names of the form, equal to the `fieldName`s the API returns
abstract class AlertFormField {
  static const String name = 'name';
  static const String type = 'type';
  static const String url = 'settings.url';
  static const String host = 'settings.host';
  static const String port = 'settings.port';
  static const String security = 'settings.security';
  static const String username = 'settings.username';
  static const String password = 'settings.password';
  static const String from = 'settings.from';
  static const String fromName = 'settings.from_name';
  static const String to = 'settings.to';
  static const String subject = 'settings.subject';
  static const String message = 'settings.message';

  /// What the alert says: not part of the connection the test proves
  static const List<String> content = [name, subject, message];
}

abstract class AlertFormState {
  const AlertFormState();
}

final class AlertFormInitialState extends AlertFormState {
  const AlertFormInitialState();
}

//----------------- test of the form -----------------\\
final class AlertFormTestingState extends AlertFormState {
  const AlertFormTestingState();
}

/// The service answered: [send] says whether the test went out
final class AlertFormTestedState extends AlertFormState {
  final AlertSendModel send;

  const AlertFormTestedState(this.send);
}

final class AlertFormTestingErrorState extends AlertFormState {
  final GlobalException exception;

  const AlertFormTestingErrorState(this.exception);
}

//----------------- validation -----------------\\
/// The service refused fields (422), of a test or a save: under each field
final class AlertFormValidationErrorState extends AlertFormState {
  /// The message of each `fieldName` ([AlertFormField])
  final Map<String, String> failValidations;

  const AlertFormValidationErrorState(this.failValidations);
}

//----------------- save -----------------\\
final class AlertFormProcessInProgressState extends AlertFormState {
  const AlertFormProcessInProgressState();
}

/// Public contract: the list of alerts takes [alert] from it (the bus)
final class AlertFormProcessingOKState extends AlertFormState {
  final AlertModel alert;
  final String workspace;
  final bool created;

  const AlertFormProcessingOKState(
    this.alert, {
    required this.workspace,
    required this.created,
  });
}

final class AlertFormProcessingErrorState extends AlertFormState {
  final GlobalException exception;

  const AlertFormProcessingErrorState(this.exception);
}
