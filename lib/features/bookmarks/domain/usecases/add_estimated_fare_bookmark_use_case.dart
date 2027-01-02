import '../../../fare_finder/domain/entities/estimated_fare_result.dart';
import '../../../route_explorer/domain/entities/bus_route/bus_route.dart';
import '../repositories/bookmarks_repository.dart';

class AddEstimatedFareBookmarkUseCase {
  final BookmarksRepository _repository;

  AddEstimatedFareBookmarkUseCase(this._repository);

  Future<void> call(EstimatedFareResult estimate, [BusRoute? route]) async {
    await _repository.addEstimatedFareBookmark(estimate, route);
  }
}
