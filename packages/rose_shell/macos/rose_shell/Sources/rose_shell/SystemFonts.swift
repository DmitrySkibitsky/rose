import Cocoa

final class SystemFonts: FontsApi {
  func defaults() throws -> DesktopFonts {
    // The system's font has no family name an app may look up; Flutter knows
    // it by this one. Menlo comes with every macOS, SF Mono does not.
    DesktopFonts(interfaceFont: ".AppleSystemUIFont", monospaceFont: "Menlo")
  }

  func families() throws -> [FontFamilyInfo] {
    let manager = NSFontManager.shared
    return manager.availableFontFamilies.filter { !$0.hasPrefix(".") }.map { family in
      // A member is its name, style, weight and traits.
      let traits = manager.availableMembers(ofFontFamily: family)?.first?.last as? UInt
      let fixed = NSFontTraitMask.fixedPitchFontMask.rawValue
      return FontFamilyInfo(name: family, monospace: (traits ?? 0) & fixed != 0)
    }
  }
}
