import 'package:PiliPlusX/common/style.dart';
import 'package:PiliPlusX/common/widgets/badge.dart';
import 'package:PiliPlusX/common/widgets/image/image_save.dart';
import 'package:PiliPlusX/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlusX/common/widgets/stat/stat.dart';
import 'package:PiliPlusX/http/search.dart';
import 'package:PiliPlusX/models/common/badge_type.dart';
import 'package:PiliPlusX/models/common/stat_type.dart';
import 'package:PiliPlusX/models_new/sub/sub_detail/media.dart';
import 'package:PiliPlusX/utils/date_utils.dart';
import 'package:PiliPlusX/utils/duration_utils.dart';
import 'package:PiliPlusX/utils/page_utils.dart';
import 'package:PiliPlusX/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

// 收藏视频卡片 - 水平布局
class SubVideoCardH extends StatelessWidget {
  final SubDetailItemModel videoItem;
  final int? searchType;

  const SubVideoCardH({
    super.key,
    required this.videoItem,
    this.searchType,
  });

  @override
  Widget build(BuildContext context) {
    void onLongPress() => imageSaveDialog(
      title: videoItem.title,
      cover: videoItem.cover,
      bvid: videoItem.bvid,
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () async {
          final res = await SearchHttp.ab2cWithDimension(bvid: videoItem.bvid);
          final cid = res?.cid;
          if (cid != null) {
            PageUtils.toVideoPage(
              bvid: videoItem.bvid,
              cid: cid,
              cover: videoItem.cover,
              title: videoItem.title,
              dimension: res!.dimension,
            );
          }
        },
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Style.safeSpace,
            vertical: 5,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  NetworkImgLayer(
                    width: 160,
                    height: 100,
                    src: videoItem.cover,
                  ),
                  PBadge(
                    text: DurationUtils.formatDuration(
                      videoItem.duration,
                    ),
                    right: 6.0,
                    bottom: 6.0,
                    type: PBadgeType.gray,
                  ),
                ],
              ),
              const SizedBox(width: 10),
              content(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget content(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              videoItem.title!,
              textAlign: TextAlign.start,
              style: const TextStyle(
                letterSpacing: 0.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            DateFormatUtils.dateFormat(videoItem.pubtime),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            spacing: 8,
            children: [
              StatWidget(
                type: StatType.play,
                value: videoItem.cntInfo?.play,
              ),
              StatWidget(
                type: StatType.danmaku,
                value: videoItem.cntInfo?.danmaku,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
