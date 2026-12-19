import Foundation
import Testing

struct RunnerTests {
  @Test func keepsTheExistingSandboxIdentity() {
    #expect(Bundle.main.bundleIdentifier == "com.artemchep.fifteenpuzzle")
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String == "Game of Fifteen")
    #expect(
      Bundle.main.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String
        == "public.app-category.puzzle-games")
  }
}
