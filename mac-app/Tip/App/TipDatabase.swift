import Foundation
import OSLog
import SQLite
import SwiftUI

final class TipDatabase {

    private let logger = Logger(subsystem: "tanin.tip", category: "TipDatabase")
    private let dbPath: URL
    private let db: Connection

    init() {
        do {
            let path = try! FileManager.default.url(
                for: .libraryDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: false
            )

            dbPath = path.appendingPathComponent("db")
            logger.info("DB: \(self.dbPath.path, privacy: .public)")

            if !FileManager.default.fileExists(atPath: dbPath.path) {
                try FileManager.default.createDirectory(
                    atPath: dbPath.path,
                    withIntermediateDirectories: true,
                    attributes: nil
                )
            }
        } catch {
            logger.error("Cannot create directory for Database: \(error, privacy: .public)")
        }

        do {
            db = try Connection("\(dbPath)/tip.db")
        } catch {
            logger.error("Cannot create connection for Database: \(self.dbPath.path, privacy: .public)")
            fatalError("Cannot create connection for Database ")
        }

        #if DEBUG
            db.trace { self.logger.trace("\($0, privacy: .private)") }
        #endif

        initialize()
    }

    private func initialize() {
        // Create table for Configuration
        let config = Configuration.table
        do {
            try db.run(
                config.create(ifNotExists: true) { table in
                    table.column(Configuration.Row.id, primaryKey: true)
                    table.column(Configuration.Row.name)
                    table.column(Configuration.Row.description)
                    table.column(Configuration.Row.type)
                    table.column(Configuration.Row.enabled, defaultValue: false)
                    table.column(Configuration.Row.matches, defaultValue: "")
                    table.column(Configuration.Row.details, defaultValue: "{}")

                    table.unique(Configuration.Row.id)
                }
            )

            // insert pre-defined value if not exist
            if try db.scalar(config.count) == 0 {
                // TODO: Add basic configuration into DB as a starter, maybe Text Length, Unix Timestamp, and open Google
                try db.run(
                    config.insertMany([
                        Configuration(
                            id: Configuration.Constants.default1,
                            name: "Convert Unix Timestamp",
                            description: "Tip to convert Unix timestamp to human-readable time",
                            type: 1,
                            isEnabled: true,
                            matches: .regex(
                                Configuration.Match.RegexMatching(
                                    #"""
                                        \d{10}
                                    """#.trimmingCharacters(in: .whitespacesAndNewlines)
                                )
                            ),
                            detailsInJson: #"""
                                {
                                    "label": "{output}"
                                }
                                """#.trimmingCharacters(in: .whitespacesAndNewlines)
                        ),
                        Configuration(
                            id: Configuration.Constants.default2,
                            name: "Open with URL",
                            description: "Tip to open the hightlighted text with Google",
                            type: 2,
                            isEnabled: true,
                            matches: .everyText(Configuration.Match.EveryTextMatching()),
                            detailsInJson: #"""
                                {
                                    "command": "https://www.google.com/search?q={input}",
                                    "label": "Search in Google"
                                }
                                """#.trimmingCharacters(in: .whitespacesAndNewlines)
                        ),
                        Configuration(
                            id: Configuration.Constants.default3,
                            name: "Text length",
                            description: "Tip to calculate hightlighted text's length",
                            type: 1,
                            isEnabled: true,
                            matches: .everyText(Configuration.Match.EveryTextMatching()),
                            detailsInJson: #"""
                                {
                                    "matches": {
                                      "every": {
                                      }
                                    },
                                    "command": "length",
                                    "label": "Text length: {output}"
                                }
                                """#.trimmingCharacters(in: .whitespacesAndNewlines)
                        ),
                        // TODO: We decided to launch v1 with no Execute Tip
                        //                        Configuration(
                        //                            id: Configuration.Constants.default4,
                        //                            name: "Execute text as a script",
                        //                            description: "Tip to execute hightlighted text as script with #!",
                        //                            type: 4,
                        //                            isEnabled: true,
                        //                            matches: .everyText(Configuration.Match.EveryTextMatching()),
                        //                            detailsInJson: #"""
                        //                                {
                        //                                    "command": "/bin/bash",
                        //                                    "label": "Execute as script\n\n{input}\n"
                        //                                }
                        //                                """#.trimmingCharacters(in: .whitespacesAndNewlines)
                        //                        ),
                    ])
                )
            }
        } catch {
            logger.error("Cannot create Configuration Table: \(error, privacy: .public)")
        }
    }

    func insert<T: Encodable>(_ table: SQLite.Table, with value: T) {
        do {
            try db.run(table.insert(or: .replace, encodable: value))
        } catch {
            logger.error("Cannot create: \(error, privacy: .public)")
        }
    }

    func query<T: Decodable>(_ table: SQLite.Table, configure: ((SQLite.Table) -> SQLite.Table)? = nil) -> [T]? {
        do {
            var _table = table
            if let configure {
                _table = configure(table)
            }
            return try db.prepareRowIterator(_table).map { row in
                return try row.decode()
            }
        } catch {
            logger.error("Cannot query: \(error, privacy: .public)")
        }
        return nil
    }

    func queryOne<T: Decodable>(_ table: SQLite.Table, configure: ((SQLite.Table) -> SQLite.Table)? = nil) -> T? {
        do {
            var _table = table
            if let configure {
                _table = configure(table)
            }
            return try db.pluck(_table).map { row in
                return try row.decode()
            }
        } catch {
            logger.error("Cannot query: \(error, privacy: .public)")
        }
        return nil
    }

    @discardableResult
    func update<T: Encodable & Identifiable>(
        _ table: SQLite.Table,
        value: T,
        configure: ((SQLite.Table) -> SQLite.Table)
    ) -> Int? {
        do {
            let _table = configure(table)
            return try db.run(
                _table.update(value)
            )
        } catch {
            logger.error("Cannot update: \(error, privacy: .public)")
        }
        return nil
    }

    @discardableResult
    func delete(_ table: SQLite.Table, configure: ((SQLite.Table) -> SQLite.Table)? = nil) -> Int? {
        do {
            var _table = table
            if let configure {
                _table = configure(table)
            }
            return try db.run(
                _table.delete()
            )
        } catch {
            logger.error("Cannot delete: \(error, privacy: .public)")
        }
        return nil
    }
}

struct DbKey: EnvironmentKey {
    static var defaultValue: TipDatabase = TipDatabase()
}

extension EnvironmentValues {
    var db: TipDatabase {
        get { self[DbKey.self] }
        set { self[DbKey.self] = newValue }
    }
}
