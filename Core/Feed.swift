import Foundation

#if canImport(FoundationXML)
  import FoundationXML
#endif
struct Story: Identifiable, Codable, Equatable {
  let title: String, id: URL, date: String
}
final class Feed: NSObject, XMLParserDelegate {
  var stories = [Story](), fields = [String: String](), buffer = ""
  func parser(
    _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
    qualifiedName: String?, attributes attributeDict: [String: String]
  ) {
    buffer = ""
    if elementName == "item" { fields = [:] }
  }
  func parser(_ parser: XMLParser, foundCharacters string: String) { buffer += string }
  func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
    buffer += String(decoding: CDATABlock, as: UTF8.self)
  }
  func parser(
    _ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
    qualifiedName: String?
  ) {
    fields[elementName] = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
    if elementName == "item", let url = URL(string: fields["link"] ?? ""), url.scheme == "https",
      let title = fields["title"], !stories.contains(where: { $0.id == url })
    {
      stories.append(Story(title: title, id: url, date: fields["pubDate"] ?? ""))
    }
  }
}

func readFeed(_ data: Data) throws -> [Story] {
  let feed = Feed()
  let parser = XMLParser(data: data)
  parser.delegate = feed
  parser.shouldResolveExternalEntities = false
  guard parser.parse(), !feed.stories.isEmpty else { throw URLError(.cannotParseResponse) }
  return feed.stories
}
