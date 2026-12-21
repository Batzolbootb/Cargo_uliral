/// Хэрэглэгчид шууд харуулах алдаа. Өгөгдлийн давхарга SQLite, Firebase-ийн
/// алдааг үүн рүү хөрвүүлдэг тул UI тэдгээр сангийн алдааг мэдэх шаардлагагүй.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Сервертэй холбогдож чадсангүй.
class OfflineException extends AppException {
  const OfflineException() : super('Интернэт холболтоо шалгаад дахин оролдоно уу');
}

/// Дурын алдааг хэрэглэгчид харуулах мессеж болгоно.
String messageOf(Object error) =>
    error is AppException ? error.message : 'Алдаа гарлаа. Дахин оролдоно уу';
