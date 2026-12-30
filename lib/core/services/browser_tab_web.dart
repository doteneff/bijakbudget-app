import 'dart:js_interop';

@JS('matchMedia')
external _MediaQuery _matchMedia(String query);

extension type _MediaQuery(JSObject _) implements JSObject {
  external bool get matches;
}

/// Whether the app runs in an ordinary browser tab, not from the home screen.
bool get inBrowserTab => !_matchMedia('(display-mode: standalone)').matches;
