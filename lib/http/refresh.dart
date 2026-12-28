import 'package:PiliPlusX/http/api.dart';
import 'package:PiliPlusX/http/init.dart';
import 'package:PiliPlusX/http/loading_state.dart';
import 'package:PiliPlusX/utils/accounts/account.dart';
import 'package:PiliPlusX/utils/app_sign.dart';
import 'package:PiliPlusX/utils/utils.dart';
import 'package:dio/dio.dart' show Options;
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;

abstract final class RefreshHttp {
  static Future<LoadingState<Map>> oauthInfo(LoginAccount account) async {
    final params = {
      'access_key': account.accessKey,
    };
    AppSign.appSign(params);
    final res = await Request().get(
      Api.oauthInfo,
      queryParameters: params,
      options: Options(extra: {'account': account}),
    );
    if (kDebugMode) {
      final json = Utils.jsonEncoder.convert(res.data);
      await Utils.copyText(json, needToast: false);
      debugPrint('oauthInfo:\n$json');
    }
    if (res.data['code'] == 0) {
      final Map map = res.data['data'];
      return Success(map);
    } else {
      return Error(res.data['message']);
    }
  }

  static Future<LoadingState<Map>> refreshToken(LoginAccount account) async {
    final params = {
      'access_key': account.accessKey,
      'refresh_token': account.refresh,
    };
    AppSign.appSign(params);
    final res = await Request().post(
      Api.refreshToken,
      queryParameters: params,
      options: Options(extra: {'account': account}),
    );
    if (kDebugMode) {
      final json = Utils.jsonEncoder.convert(res.data);
      await Utils.copyText(json, needToast: false);
      debugPrint('refreshToken:\n$json');
    }
    if (res.data['code'] == 0) {
      final Map map = res.data['data'];
      return Success(map);
    } else {
      return Error(res.data['message']);
    }
  }

  static Future<LoadingState<void>> confirmRefresh(
    LoginAccount account, {
    required String session,
  }) async {
    final params = {
      'access_key': account.accessKey,
      'refresh_token': account.refresh,
      'mid': account.mid,
      'session': session,
    };
    AppSign.appSign(params);
    final res = await Request().post(
      Api.confirmRefresh,
      queryParameters: params,
    );
    if (kDebugMode) {
      final json = Utils.jsonEncoder.convert(res.data);
      await Utils.copyText(json, needToast: false);
      debugPrint('confirmRefresh:\n$json');
    }
    if (res.data['code'] == 0) {
      return const Success(null);
    } else {
      return Error(res.data['message']);
    }
  }
}
