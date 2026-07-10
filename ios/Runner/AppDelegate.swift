import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Key de Google Maps leída desde el .env empaquetado (debug→dev, release→prod).
    let mapsKey = readEnvValue(key: "GOOGLE_MAPS_IOS_API_KEY")
      ?? "YOUR_GOOGLE_MAPS_IOS_API_KEY"
    GMSServices.provideAPIKey(mapsKey)

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Lee una variable del archivo .env.<entorno> empaquetado como asset Flutter.
  ///
  /// En DEBUG usa `.env.dev`; en release/profile usa `.env.prod`. Devuelve nil
  /// si el archivo, la clave o el valor no existen (la app degrada sin mapas).
  private func readEnvValue(key: String) -> String? {
    #if DEBUG
      let assetName = ".env.dev"
    #else
      let assetName = ".env.prod"
    #endif

    let assetKey = FlutterDartProject.lookupKey(forAsset: assetName)
    guard
      let path = Bundle.main.path(forResource: assetKey, ofType: nil),
      let contents = try? String(contentsOfFile: path, encoding: .utf8)
    else { return nil }

    for rawLine in contents.split(whereSeparator: { $0 == "\n" || $0 == "\r" }) {
      let line = rawLine.trimmingCharacters(in: .whitespaces)
      if line.isEmpty || line.hasPrefix("#") { continue }
      guard let eq = line.firstIndex(of: "=") else { continue }
      let name = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
      guard name == key else { continue }
      var value = String(line[line.index(after: eq)...])
        .trimmingCharacters(in: .whitespaces)
      // Quita comillas envolventes si las hubiera.
      if value.count >= 2,
        (value.hasPrefix("\"") && value.hasSuffix("\""))
          || (value.hasPrefix("'") && value.hasSuffix("'"))
      {
        value = String(value.dropFirst().dropLast())
      }
      return value.isEmpty ? nil : value
    }
    return nil
  }
}
