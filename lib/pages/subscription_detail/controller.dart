import 'package:PiliPlus/http/fav.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/sub/sub/list.dart';
import 'package:PiliPlus/models_new/sub/sub_detail/data.dart';
import 'package:PiliPlus/models_new/sub/sub_detail/media.dart';
import 'package:PiliPlus/pages/common/common_list_controller.dart';
import 'package:PiliPlus/pages/common/page_order/page_order_mixin.dart';
import 'package:PiliPlus/services/history_progress_cache.dart';
import 'package:get/get.dart';

class SubDetailController
    extends CommonListController<SubDetailData, SubDetailItemModel>
    with PageOrderMixin {
  late int id;
  String? heroTag;
  SubItemModel? subInfo;

  @override
  int get count => subInfo?.mediaCount ?? 0;

  @override
  int get ps => _ps;
  static const _ps = 20;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    id = args['id'];
    subInfo = args['subInfo'];
    heroTag = args['heroTag'];

    if (count != 0) {
      updatePageOrderOnly(true);
      page = 1;
    }
    queryData();
  }

  @override
  List<SubDetailItemModel>? getDataList(SubDetailData response) {
    subInfo = response.info;
    return response.medias;
  }

  @override
  void checkIsEnd(int length) {
    if (pageDesc) {
      if (page == 1) isEnd = true;
    } else {
      final count = subInfo?.mediaCount;
      if (count != null && length >= count) {
        isEnd = true;
      }
    }
  }

  @override
  Future<LoadingState<SubDetailData>> customGetData() async {
    // 訂閱清單 API 不回傳觀看進度，用觀看紀錄補上（回報 G99Z7Q）。
    final (res, _) = await (
      FavHttp.favSeasonList(
        id: id,
        ps: _ps,
        pn: page,
        pageDesc: pageDesc,
      ),
      HistoryProgressCache.ensureLoaded(),
    ).wait;
    if (res case Success(:final response)) {
      for (final item in response.medias ?? const <SubDetailItemModel>[]) {
        item.history ??= HistoryProgressCache.lookup(item.bvid);
      }
    }
    return res;
  }
}
