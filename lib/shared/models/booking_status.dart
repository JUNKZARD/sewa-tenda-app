enum BookingStatus {
  booked('booked'),
  ongoing('ongoing'),
  returned('returned'),
  cancelled('cancelled'),
  rejected('rejected');

  const BookingStatus(this.value);

  final String value;

  static BookingStatus fromValue(String value) {
    for (final status in BookingStatus.values) {
      if (status.value == value) {
        return status;
      }
    }
    throw ArgumentError.value(value, 'value', 'Status booking tidak dikenal');
  }
}
