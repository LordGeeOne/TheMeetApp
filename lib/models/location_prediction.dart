class LocationPrediction {
  final String placeId;
  final String description;

  LocationPrediction(this.placeId, this.description);

  @override
  String toString() => description;
}
