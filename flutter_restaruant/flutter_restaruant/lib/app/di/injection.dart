import 'package:get_it/get_it.dart';

import '../../api/api_barrel.dart';
import '../../data_layer/datasources/datasources_barrel.dart';
import '../../data_layer/repositories/repositories_barrel.dart';
import '../../domain/repositories/repositories_barrel.dart';
import '../../features/manager/manager_barrel.dart';
import '../constants/constants_barrel.dart';

final getIt = GetIt.instance;

void setupInjection() {
  // Network services
  getIt.registerLazySingleton<DioClient>(() => dioClient);
  getIt.registerLazySingleton<APIClz>(() => APIClz(getIt<DioClient>().dio));

  // Managers
  getIt.registerLazySingleton<SignInManager>(() => SignInManager());
  getIt.registerLazySingleton<FcmManager>(() => FcmManager());
  getIt.registerLazySingleton<AdCounterManager>(() => AdCounterManager());

  // Data sources
  getIt.registerLazySingleton<FavorDataSource>(() => FavorDataSource());
  getIt.registerLazySingleton<UgcNoteDataSource>(() => UgcNoteDataSource());
  getIt.registerLazySingleton<FoodMapDataSource>(() => FoodMapDataSource());

  // Repositories
  getIt.registerLazySingleton<MainRepository>(
    () => MainRepo(
      api: getIt<APIClz>(),
      locale: Constants.locale,
      favorDataSource: getIt<FavorDataSource>(),
    ),
  );
  getIt.registerLazySingleton<RestaurantDetailRepository>(
    () => RestaurantDetailRepo(
      api: getIt<APIClz>(),
      locale: Constants.locale,
      favorDataSource: getIt<FavorDataSource>(),
    ),
  );
  getIt.registerLazySingleton<FavorRepository>(
    () => FavorRepo(favorDataSource: getIt<FavorDataSource>()),
  );
  getIt.registerLazySingleton<SignInRepository>(() => SignInRepo());
  getIt.registerLazySingleton<SettingsRepository>(() => const SettingsRepo());
  getIt.registerLazySingleton<MenuVisionRepository>(() => MenuVisionRepo());
  getIt.registerLazySingleton<AiFoodieRepository>(() => AiFoodieRepo());
  getIt.registerLazySingleton<ReviewSummaryRepository>(
    () => ReviewSummaryRepo(),
  );
  getIt.registerLazySingleton<YelpBusinessRepository>(
    () => YelpBusinessRepo(api: getIt<APIClz>(), locale: Constants.locale),
  );
  getIt.registerLazySingleton<YelpEventRepository>(
    () => YelpEventRepo(api: getIt<APIClz>(), locale: Constants.locale),
  );
  getIt.registerLazySingleton<YelpCategoryRepository>(
    () => YelpCategoryRepo(api: getIt<APIClz>(), locale: Constants.locale),
  );
  getIt.registerLazySingleton<YelpAutocompleteRepository>(
    () => YelpAutocompleteRepo(api: getIt<APIClz>(), locale: Constants.locale),
  );
  getIt.registerLazySingleton<UgcNoteRepository>(
    () => UgcNoteRepo(dataSource: getIt<UgcNoteDataSource>()),
  );
  getIt.registerLazySingleton<FoodMapRepository>(
    () => FoodMapRepo(dataSource: getIt<FoodMapDataSource>()),
  );
  getIt.registerLazySingleton<FoodCrawlRepository>(
    () => FoodCrawlRepo(detailRepository: getIt<RestaurantDetailRepository>()),
  );
  getIt.registerLazySingleton<AnnouncementRepository>(() => AnnouncementRepo());
}
