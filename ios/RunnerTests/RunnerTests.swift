import Foundation
import Testing

struct RunnerTests {
  @Test func usesExistingPreferenceDomain() {
    #expect(Bundle.main.bundleIdentifier == "com.artemchep.fifteenpuzzle")
  }

  @Test func resolvesApplicationSceneDelegate() throws {
    let manifest = try #require(
      Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest") as? [String: Any])
    let scenes = try #require(manifest["UISceneConfigurations"] as? [String: [[String: String]]])
    let scene = try #require(scenes["UIWindowSceneSessionRoleApplication"]?.first)
    let delegate = try #require(scene["UISceneDelegateClassName"])
    #expect(NSClassFromString(delegate) != nil)
    #expect(scene["UISceneStoryboardFile"] == "Main")
  }
}
