import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/private_api.dart';

const _path = '/api/v1/me';

final accountProfileProvider = FutureProvider.autoDispose<AccountProfile>((
  ref,
) async {
  final api = await ref.watch(privateApiProvider.future);
  final response = await api.request(
    'GET',
    _path,
    query: {'include_plan': true},
  );
  final meta = response['meta'];
  final plan = meta is Map<String, dynamic> ? meta['plan_key'] : null;
  return AccountProfile.fromJson(
    response['data'] as Map<String, dynamic>,
    planKey: plan is String && plan.isNotEmpty ? plan : null,
  );
}, retry: (_, _) => null);

class AccountProfile {
  AccountProfile.fromJson(Map<String, dynamic> data, {this.planKey})
    : email = data['email'] as String,
      name = data['display_name'] as String?,
      status = data['status'] as String,
      timezone = data['timezone'] as String;

  final String email, status, timezone;
  final String? name, planKey;

  static Future<void> save(PrivateApi api, String name, String timezone) async {
    await api.mutate(
      'PATCH',
      _path,
      {'display_name': name.isEmpty ? null : name, 'timezone': timezone},
      const Uuid().v4(),
      null,
    );
  }
}
