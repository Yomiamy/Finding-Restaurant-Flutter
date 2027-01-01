import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';

class _NoAnnouncementRepository implements AnnouncementRepository {
  @override
  Future<AnnouncementEntity?> check() async => null;
}

/// 沒有公告的主頁。App 內的 `AnnouncementBloc` 由 `main.dart` 提供，
/// 單獨掛載主頁的測試用這個補上。
Widget mainPageWithoutAnnouncement() => BlocProvider<AnnouncementBloc>(
  create: (_) => AnnouncementBloc(repository: _NoAnnouncementRepository()),
  child: const MainPage(),
);
