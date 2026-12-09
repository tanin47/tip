import Foundation
import SwiftUI

/// Renders markdown: headings, paragraphs, lists, quotes, code blocks, tables and rules, with inline styles and links.
///
/// SwiftUI's Text only renders inline markdown, so this splits the text into blocks with Foundation's markdown parser
/// and lays out each one. A line break inside a paragraph is kept, since agents often reply with text, such as an
/// email, whose lines matter.
struct MarkdownView: View {

    private let blocks: [MarkdownBlock]

    init(_ markdown: String) {
        blocks = MarkdownBlock.parse(markdown)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                MarkdownBlockView(block: block)
                    .padding(.top, index == 0 ? 0 : spacing(between: blocks[index - 1], and: block))
            }
        }
    }

    /// Items of the same list sit closer together than other blocks.
    private func spacing(between previous: MarkdownBlock, and block: MarkdownBlock) -> CGFloat {
        return previous.listID != nil && previous.listID == block.listID ? 4 : 8
    }
}

struct MarkdownBlock: Identifiable {

    enum Kind {
        case paragraph
        case header(level: Int)
        case code
        case thematicBreak
        case table(rows: [TableRow])
    }

    struct TableRow {
        let id: Int
        let isHeader: Bool
        var cells: [AttributedString]
    }

    let id: Int
    var kind: Kind
    var content: AttributedString
    /// How many lists the block is in.
    var listDepth = 0
    /// The outermost list the block is in.
    var listID: Int?
    /// The bullet or number, on the first block of a list item.
    var listMarker: String?
    var isQuote = false

    static func parse(_ markdown: String) -> [MarkdownBlock] {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .full,
            failurePolicy: .returnPartiallyParsedIfPossible
        )
        guard let parsed = try? AttributedString(markdown: keepingLineBreaks(markdown), options: options) else {
            return [MarkdownBlock(id: 0, kind: .paragraph, content: AttributedString(markdown))]
        }

        var blocks: [MarkdownBlock] = []
        var markedItems: Set<Int> = []

        for (intent, range) in parsed.runs[\.presentationIntent] {
            let content = AttributedString(parsed[range])
            // The components go from the innermost block outward.
            guard let intent, let innermost = intent.components.first else {
                blocks.append(MarkdownBlock(id: -(blocks.count + 1), kind: .paragraph, content: content))
                continue
            }
            let components = intent.components

            if let table = components.first(where: { if case .table = $0.kind { true } else { false } }) {
                appendTableCell(content, components: components, table: table, to: &blocks)
                continue
            }

            var block = MarkdownBlock(id: innermost.identity, kind: .paragraph, content: content)
            switch innermost.kind {
            case .header(let level):
                block.kind = .header(level: level)
            case .codeBlock:
                block.kind = .code
                if block.content.characters.last == "\n" {
                    block.content.characters.removeLast()
                }
            case .thematicBreak:
                block.kind = .thematicBreak
            default:
                break
            }

            for (index, component) in components.enumerated() {
                switch component.kind {
                case .orderedList, .unorderedList:
                    // The last one is the outermost.
                    block.listID = component.identity
                case .listItem(let ordinal):
                    block.listDepth += 1
                    // Mark only the item's first block, with the innermost item's bullet or number.
                    if block.listMarker == nil && !markedItems.contains(component.identity) && block.listDepth == 1 {
                        markedItems.insert(component.identity)
                        let isOrdered =
                            index + 1 < components.count
                            && { if case .orderedList = components[index + 1].kind { true } else { false } }()
                        block.listMarker = isOrdered ? "\(ordinal)." : "•"
                    }
                case .blockQuote:
                    block.isQuote = true
                default:
                    break
                }
            }

            blocks.append(block)
        }

        return blocks
    }

    private static func appendTableCell(
        _ cell: AttributedString,
        components: [PresentationIntent.IntentType],
        table: PresentationIntent.IntentType,
        to blocks: inout [MarkdownBlock]
    ) {
        guard
            let row = components.first(where: {
                switch $0.kind {
                case .tableHeaderRow, .tableRow: true
                default: false
                }
            })
        else { return }
        let isHeader = if case .tableHeaderRow = row.kind { true } else { false }

        if let last = blocks.indices.last, blocks[last].id == table.identity,
            case .table(var rows) = blocks[last].kind
        {
            if let lastRow = rows.indices.last, rows[lastRow].id == row.identity {
                rows[lastRow].cells.append(cell)
            } else {
                rows.append(TableRow(id: row.identity, isHeader: isHeader, cells: [cell]))
            }
            blocks[last].kind = .table(rows: rows)
        } else {
            let rows = [TableRow(id: row.identity, isHeader: isHeader, cells: [cell])]
            blocks.append(MarkdownBlock(id: table.identity, kind: .table(rows: rows), content: AttributedString()))
        }
    }

    /// Ends each line that the next line continues, in the same paragraph, with a hard line break (`\`), so the line
    /// break is shown instead of being joined into a space. Lines in code blocks, and lines before a new block, stay as
    /// they are.
    static func keepingLineBreaks(_ markdown: String) -> String {
        let lines = markdown.components(separatedBy: "\n")
        var result: [String] = []
        var isInCodeBlock = false

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if isFence(trimmed) {
                isInCodeBlock.toggle()
                result.append(line)
                continue
            }
            let next = index + 1 < lines.count ? lines[index + 1].trimmingCharacters(in: .whitespaces) : ""
            let continues =
                !isInCodeBlock && !trimmed.isEmpty && !isSingleLineBlock(trimmed) && !startsBlock(next)
                && !trimmed.hasSuffix("\\")
            result.append(continues ? line + "\\" : line)
        }
        return result.joined(separator: "\n")
    }

    private static func isFence(_ line: String) -> Bool {
        return line.hasPrefix("```") || line.hasPrefix("~~~")
    }

    /// A line that is a whole block by itself: a heading, a table row or a rule.
    private static func isSingleLineBlock(_ line: String) -> Bool {
        return line.hasPrefix("#") || line.hasPrefix("|") || isRule(line)
    }

    private static func isRule(_ line: String) -> Bool {
        return line.range(of: #"^([-*_])(\s*\1){2,}\s*$"#, options: .regularExpression) != nil
    }

    /// Whether the line starts a new block, so the line before it doesn't continue into it.
    private static func startsBlock(_ line: String) -> Bool {
        if line.isEmpty || isSingleLineBlock(line) || isFence(line) || line.hasPrefix(">") {
            return true
        }
        return line.range(of: #"^([-*+]|\d+[.)])(\s|$)"#, options: .regularExpression) != nil
    }
}

private struct MarkdownBlockView: View {
    let block: MarkdownBlock

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if block.listDepth > 0 {
                Text(block.listMarker ?? "")
                    .frame(minWidth: 14, alignment: .trailing)
            }
            content
        }
        .padding(.leading, CGFloat(max(block.listDepth - 1, 0)) * 20)
        .padding(.leading, block.isQuote ? 12 : 0)
        .overlay(alignment: .leading) {
            if block.isQuote {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color.secondary.opacity(0.5))
                    .frame(width: 3)
            }
        }
        .foregroundStyle(block.isQuote ? Color.secondary : Color.primary)
    }

    @ViewBuilder
    private var content: some View {
        switch block.kind {
        case .paragraph:
            text(block.content)
        case .header(let level):
            text(block.content)
                .font(.system(size: level == 1 ? 18 : level == 2 ? 16 : 14, weight: level == 1 ? .bold : .semibold))
                .padding(.top, 4)
        case .code:
            ScrollView(.horizontal, showsIndicators: false) {
                text(block.content)
                    .font(.system(size: 12, design: .monospaced))
                    .fixedSize()
                    .padding(8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.secondary.opacity(0.12))
            )
        case .thematicBreak:
            Divider()
                .padding(.vertical, 4)
        case .table(let rows):
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                ForEach(rows, id: \.id) { row in
                    GridRow {
                        ForEach(Array(row.cells.enumerated()), id: \.offset) { _, cell in
                            text(cell)
                                .fontWeight(row.isHeader ? .semibold : nil)
                        }
                    }
                    if row.isHeader {
                        Divider()
                            .gridCellUnsizedAxes(.horizontal)
                    }
                }
            }
        }
    }

    private func text(_ content: AttributedString) -> some View {
        Text(content)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("chat-reply")
    }
}
