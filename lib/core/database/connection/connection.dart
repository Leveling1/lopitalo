/// Ouverture de la base chiffrée, selon la plateforme.
export 'connection_stub.dart'
    if (dart.library.ffi) 'connection_native.dart'
    if (dart.library.js_interop) 'connection_web.dart';
