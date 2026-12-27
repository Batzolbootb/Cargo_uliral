/// Хэрэглэгчид шууд харуулах алдаа. Өгөгдлийн давхарга Firebase-ийн алдааг үүн
/// рүү хөрвүүлдэг тул UI тэр сангийн алдааг мэдэх шаардлагагүй.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Дурын алдааг хэрэглэгчид харуулах мессеж болгоно.
String messageOf(Object error) =>
    error is AppException ? error.message : 'Алдаа гарлаа. Дахин оролдоно уу';
