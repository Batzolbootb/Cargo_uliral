/// Дэлгэцийн өгөгдлийн төлөв: ачаалж буй, алдаа, өгөгдөлтэй.
/// Хоосон төлөв нь `Loaded`-ийн хоосон жагсаалт.
///
/// sealed — бүх дэд төрөл энэ файлд байх тул switch-д аль нэгийг нь орхивол
/// компилятор алдаа заана.
sealed class LoadState<T> {
  const LoadState();
}

class Loading<T> extends LoadState<T> {
  const Loading();
}

class Loaded<T> extends LoadState<T> {
  const Loaded(this.data);

  final T data;
}

class Failed<T> extends LoadState<T> {
  const Failed(this.message);

  final String message;
}
