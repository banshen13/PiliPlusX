import 'package:PiliPlusX/http/loading_state.dart';
import 'package:PiliPlusX/http/user.dart';
import 'package:PiliPlusX/models_new/follow/data.dart';
import 'package:PiliPlusX/pages/follow_type/controller.dart';

class FollowSameController extends FollowTypeController {
  @override
  Future<LoadingState<FollowData>> customGetData() =>
      UserHttp.sameFollowing(mid: mid, pn: page);
}
