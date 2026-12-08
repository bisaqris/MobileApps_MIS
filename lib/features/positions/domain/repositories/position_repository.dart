import '../entities/position.dart';

abstract class PositionRepository {
  Future<List<Position>> fetchPositions({String query = ''});
  Future<void> createPosition(Position position);
  Future<void> updatePosition(Position position);
  Future<void> deletePosition(String id);
}
