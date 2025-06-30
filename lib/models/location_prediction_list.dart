import 'package:the_meet_app/models/location_prediction.dart';

class LocationPredictionList {
  final List<LocationPrediction> predictions;

  const LocationPredictionList(this.predictions);

  List<LocationPrediction> asList() => predictions;
  
  bool get isEmpty => predictions.isEmpty;
  bool get isNotEmpty => predictions.isNotEmpty;
  int get length => predictions.length;
  LocationPrediction operator [](int index) => predictions[index];
}
