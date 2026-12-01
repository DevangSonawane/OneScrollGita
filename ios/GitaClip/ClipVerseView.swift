// The App Clip's one screen (docs/PRD_v17.md section 1): a verse like the
// reader shows it, on solid paper colours (reading text is never on glass),
// with Apple's install banner at the bottom. Dataset text only.

import StoreKit
import SwiftUI
import UIKit

struct ClipVerseView: View {
  @EnvironmentObject private var model: ClipModel

  var body: some View {
    ZStack {
      Color.clipBackground.ignoresSafeArea()
      if let verse = model.verse {
        ScrollView {
          VStack(alignment: .leading, spacing: 24) {
            header(verse)
            sanskrit(verse)
            transliteration(verse)
            translation(verse)
            Text(Scripture.shared.attribution)
              .font(.footnote)
              .foregroundStyle(Color.clipTextSecondary)
          }
          .padding(.horizontal, 24)
          .padding(.top, 24)
          // Room for the install banner, so nothing hides behind it.
          .padding(.bottom, 140)
          .frame(maxWidth: 640, alignment: .leading)
          .frame(maxWidth: .infinity)
        }
      } else {
        Text("This verse could not be opened.")
          .foregroundStyle(Color.clipTextSecondary)
      }
    }
    .appStoreOverlay(isPresented: $model.showOverlay) {
      SKOverlay.AppClipConfiguration(position: .bottom)
    }
    .tint(.clipAccent)
  }

  private func header(_ verse: Verse) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Bhagavad-gītā \(verse.label)")
            .font(.custom("Literata", size: 28, relativeTo: .title).weight(.semibold))
            .foregroundStyle(Color.clipText)
          Text(verse.reference)
            .font(.subheadline)
            .foregroundStyle(Color.clipTextSecondary)
        }
        Spacer(minLength: 12)
        LanguageSwitch(language: $model.language)
      }
    }
    .accessibilityElement(children: .contain)
  }

  private func sanskrit(_ verse: Verse) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      ForEach(Array(verse.sanskrit.enumerated()), id: \.offset) { _, line in
        Text(line)
      }
    }
    .font(.custom("Tiro Devanagari Sanskrit", size: 22, relativeTo: .title3))
    .foregroundStyle(Color.clipText)
    .lineSpacing(6)
  }

  private func transliteration(_ verse: Verse) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      ForEach(Array(verse.transliteration.enumerated()), id: \.offset) { _, line in
        Text(line)
      }
    }
    .font(.custom("Literata", size: 17, relativeTo: .body).italic())
    .foregroundStyle(Color.clipTextSecondary)
  }

  private func translation(_ verse: Verse) -> some View {
    let text = verse.translation(model.language)
    let isHindi = model.language == "hi" && text != verse.en
    return VStack(alignment: .leading, spacing: 8) {
      Text("TRANSLATION")
        .font(.caption.weight(.semibold))
        .tracking(1.2)
        .foregroundStyle(Color.clipAccent)
      Text(text)
        .font(
          isHindi
            ? .custom("Noto Serif Devanagari", size: 19, relativeTo: .body)
            : .custom("Literata", size: 19, relativeTo: .body)
        )
        .foregroundStyle(Color.clipText)
        .lineSpacing(5)
        .textSelection(.enabled)
    }
  }
}

/// EN | हि for the translation, like the reader's switch.
private struct LanguageSwitch: View {
  @Binding var language: String

  var body: some View {
    Picker("Translation language", selection: $language) {
      Text("EN").tag("en")
      Text("हि").tag("hi")
    }
    .pickerStyle(.segmented)
    .frame(width: 112)
    .frame(minHeight: 48)
  }
}

extension Color {
  /// The app's paper colours (lib/core/design/tokens.dart), light and dark.
  static let clipBackground = dynamic(light: 0xFBF8F3, dark: 0x14110F)
  static let clipText = dynamic(light: 0x232120, dark: 0xEDE6DC)
  static let clipTextSecondary = dynamic(light: 0x5F5850, dark: 0xB5ACA0)
  static let clipAccent = dynamic(light: 0xA04A12, dark: 0xE39A5E)

  private static func dynamic(light: UInt32, dark: UInt32) -> Color {
    Color(
      UIColor { traits in
        let hex = traits.userInterfaceStyle == .dark ? dark : light
        return UIColor(
          red: CGFloat((hex >> 16) & 0xFF) / 255,
          green: CGFloat((hex >> 8) & 0xFF) / 255,
          blue: CGFloat(hex & 0xFF) / 255,
          alpha: 1)
      })
  }
}
