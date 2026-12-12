import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Attente après la dernière frappe avant de filtrer (recherche, filtres).
const Duration searchDebounce = Duration(milliseconds: 300);

/// Ne traite un événement que lorsqu'aucun autre n'arrive pendant
/// [duration] (l'utilisateur a fini de taper).
EventTransformer<E> debounce<E>([Duration duration = searchDebounce]) =>
    (events, mapper) => _debounced(events, duration).asyncExpand(mapper);

Stream<E> _debounced<E>(Stream<E> source, Duration duration) {
  final controller = StreamController<E>();
  Timer? timer;
  StreamSubscription<E>? subscription;
  controller.onListen = () {
    subscription = source.listen(
      (event) {
        timer?.cancel();
        timer = Timer(duration, () => controller.add(event));
      },
      onError: controller.addError,
      onDone: () {
        timer?.cancel();
        controller.close();
      },
    );
  };
  controller.onCancel = () {
    timer?.cancel();
    return subscription?.cancel();
  };
  return controller.stream;
}
