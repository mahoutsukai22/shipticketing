import 'port.dart';

class SearchData {
  final Port? fromPort;
  final Port? toPort;
  final DateTime date;
  final int passengers;

  SearchData({
    this.fromPort,
    this.toPort,
    required this.date,
    this.passengers = 1,
  });

  SearchData copyWith({
    Port? fromPort,
    Port? toPort,
    DateTime? date,
    int? passengers,
  }) {
    return SearchData(
      fromPort: fromPort ?? this.fromPort,
      toPort: toPort ?? this.toPort,
      date: date ?? this.date,
      passengers: passengers ?? this.passengers,
    );
  }

  bool get isValid => fromPort != null && toPort != null && fromPort!.id != toPort!.id;
}
