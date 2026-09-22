import 'package:growthmd/features/measurement/adapter/models/who_lms_model.dart';

abstract interface class WhoStandardDataSource {
  Future<List<WhoLmsModel>> getLms({
    required String indicator,
    required String sex,
    required double position,
  });
}
