import SwiftUI
import AppKit

struct WatchFrame: View {
  let verse: Verse
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Text("Today").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.gitaAccent)
        Spacer()
        Text("10:09").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
      }
      VerseContent(verse: verse, language: "en")
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 12)
    .padding(.top, 10)
    .frame(width: 211, height: 257, alignment: .topLeading)
    .clipped()
    .background(Color.black)
    .environment(\.colorScheme, .dark)
  }
}

@MainActor func render(_ id: String?, _ out: String) {
  let verse = id.flatMap { Scripture.shared.verse(id: $0) } ?? Scripture.shared.daily()!
  let r = ImageRenderer(content: WatchFrame(verse: verse))
  r.scale = 2
  guard let img = r.nsImage, let tiff = img.tiffRepresentation,
        let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else { fatalError("render failed") }
  try! png.write(to: URL(fileURLWithPath: out))
  print("wrote", out, verse.id)
}

@main struct Main {
  @MainActor static func main() {
    render(nil, "watch-today.png")
    render("bg-02-047", "watch-2-47.png")
  }
}
