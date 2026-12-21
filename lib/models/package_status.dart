/// Ачааны төлөв. Дараалал нь enum-ийн дараалал — [next] үүнд тулгуурлана.
/// Өгөгдлийн санд `name` (registered, arrived, …) хадгалагдана.
enum PackageStatus {
  registered('Бүртгүүлсэн'),
  arrived('Агуулахад ирсэн'),
  shipping('Тээвэрлэж байна'),
  inUb('УБ-д ирсэн'),
  delivered('Олгосон');

  const PackageStatus(this.label);

  final String label;

  /// Дараагийн шат; сүүлийнх бол null.
  PackageStatus? get next => index + 1 < values.length ? values[index + 1] : null;
}
