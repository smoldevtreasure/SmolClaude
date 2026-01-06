import Foundation

class FileSystemService {
    var workingDirectory: URL?

    // MARK: - Tools for Claude

    func listFiles(path: String? = nil) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        let targetDir = path.map { baseDir.appendingPathComponent($0) } ?? baseDir

        do {
            let contents = try FileManager.default.contentsOfDirectory(
                at: targetDir,
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .creationDateKey],
                options: [.skipsHiddenFiles]
            )

            let files = contents.map { url -> [String: Any] in
                let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                return [
                    "name": url.lastPathComponent,
                    "type": isDir ? "directory" : "file",
                    "size": size
                ]
            }

            return ["files": files, "path": targetDir.path]
        } catch {
            return ["error": error.localizedDescription]
        }
    }

    func readFile(filename: String) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        let fileURL = baseDir.appendingPathComponent(filename)

        // Check if it's a text file or other supported type
        let ext = fileURL.pathExtension.lowercased()
        let textExtensions = ["txt", "md", "json", "csv", "xml", "html", "css", "js", "swift", "py", "rb", "yaml", "yml", "log", "rtf"]

        if textExtensions.contains(ext) || ext.isEmpty {
            do {
                let content = try String(contentsOf: fileURL, encoding: .utf8)
                return ["content": content, "filename": filename, "type": "text"]
            } catch {
                return ["error": "Could not read file: \(error.localizedDescription)"]
            }
        } else {
            return ["error": "Unsupported file type: \(ext). Supported: \(textExtensions.joined(separator: ", "))"]
        }
    }

    func writeFile(filename: String, content: String) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        let fileURL = baseDir.appendingPathComponent(filename)

        do {
            // Create directories if needed
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

            try content.write(to: fileURL, atomically: true, encoding: .utf8)
            return ["success": true, "filename": filename, "path": fileURL.path]
        } catch {
            return ["error": "Could not write file: \(error.localizedDescription)"]
        }
    }

    func createDirectory(name: String) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        let dirURL = baseDir.appendingPathComponent(name)

        do {
            try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
            return ["success": true, "directory": name, "path": dirURL.path]
        } catch {
            return ["error": "Could not create directory: \(error.localizedDescription)"]
        }
    }

    func moveFile(from: String, to: String) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        let fromURL = baseDir.appendingPathComponent(from)
        let toURL = baseDir.appendingPathComponent(to)

        do {
            // Create destination directory if needed
            let destDir = toURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: destDir, withIntermediateDirectories: true)

            try FileManager.default.moveItem(at: fromURL, to: toURL)
            return ["success": true, "from": from, "to": to]
        } catch {
            return ["error": "Could not move file: \(error.localizedDescription)"]
        }
    }

    func deleteFile(filename: String) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        let fileURL = baseDir.appendingPathComponent(filename)

        do {
            try FileManager.default.removeItem(at: fileURL)
            return ["success": true, "deleted": filename]
        } catch {
            return ["error": "Could not delete file: \(error.localizedDescription)"]
        }
    }

    func searchFiles(query: String, inContent: Bool = false) -> [String: Any] {
        guard let baseDir = workingDirectory else {
            return ["error": "No workspace selected"]
        }

        var results: [[String: Any]] = []

        let enumerator = FileManager.default.enumerator(
            at: baseDir,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        )

        while let url = enumerator?.nextObject() as? URL {
            let isFile = (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) ?? false
            guard isFile else { continue }

            let relativePath = url.path.replacingOccurrences(of: baseDir.path + "/", with: "")

            // Search in filename
            if url.lastPathComponent.localizedCaseInsensitiveContains(query) {
                results.append(["file": relativePath, "match": "filename"])
                continue
            }

            // Search in content if requested
            if inContent {
                if let content = try? String(contentsOf: url, encoding: .utf8),
                   content.localizedCaseInsensitiveContains(query) {
                    results.append(["file": relativePath, "match": "content"])
                }
            }
        }

        return ["results": results, "query": query]
    }

    // MARK: - Tool Definitions for Claude API

    static let toolDefinitions: [[String: Any]] = [
        [
            "name": "list_files",
            "description": "List files and folders in the workspace or a subdirectory",
            "input_schema": [
                "type": "object",
                "properties": [
                    "path": [
                        "type": "string",
                        "description": "Optional subdirectory path relative to workspace"
                    ]
                ],
                "required": [] as [String]
            ]
        ],
        [
            "name": "read_file",
            "description": "Read the contents of a text file",
            "input_schema": [
                "type": "object",
                "properties": [
                    "filename": [
                        "type": "string",
                        "description": "Path to the file relative to workspace"
                    ]
                ],
                "required": ["filename"]
            ]
        ],
        [
            "name": "write_file",
            "description": "Write content to a file (creates or overwrites)",
            "input_schema": [
                "type": "object",
                "properties": [
                    "filename": [
                        "type": "string",
                        "description": "Path to the file relative to workspace"
                    ],
                    "content": [
                        "type": "string",
                        "description": "Content to write to the file"
                    ]
                ],
                "required": ["filename", "content"]
            ]
        ],
        [
            "name": "create_directory",
            "description": "Create a new directory in the workspace",
            "input_schema": [
                "type": "object",
                "properties": [
                    "name": [
                        "type": "string",
                        "description": "Directory path to create"
                    ]
                ],
                "required": ["name"]
            ]
        ],
        [
            "name": "move_file",
            "description": "Move or rename a file",
            "input_schema": [
                "type": "object",
                "properties": [
                    "from": [
                        "type": "string",
                        "description": "Current file path"
                    ],
                    "to": [
                        "type": "string",
                        "description": "New file path"
                    ]
                ],
                "required": ["from", "to"]
            ]
        ],
        [
            "name": "search_files",
            "description": "Search for files by name or content",
            "input_schema": [
                "type": "object",
                "properties": [
                    "query": [
                        "type": "string",
                        "description": "Search query"
                    ],
                    "in_content": [
                        "type": "boolean",
                        "description": "Also search inside file contents"
                    ]
                ],
                "required": ["query"]
            ]
        ]
    ]

    // MARK: - Execute Tool

    func executeTool(name: String, input: [String: Any]) -> [String: Any] {
        switch name {
        case "list_files":
            return listFiles(path: input["path"] as? String)
        case "read_file":
            guard let filename = input["filename"] as? String else {
                return ["error": "filename is required"]
            }
            return readFile(filename: filename)
        case "write_file":
            guard let filename = input["filename"] as? String,
                  let content = input["content"] as? String else {
                return ["error": "filename and content are required"]
            }
            return writeFile(filename: filename, content: content)
        case "create_directory":
            guard let name = input["name"] as? String else {
                return ["error": "name is required"]
            }
            return createDirectory(name: name)
        case "move_file":
            guard let from = input["from"] as? String,
                  let to = input["to"] as? String else {
                return ["error": "from and to are required"]
            }
            return moveFile(from: from, to: to)
        case "search_files":
            guard let query = input["query"] as? String else {
                return ["error": "query is required"]
            }
            let inContent = input["in_content"] as? Bool ?? false
            return searchFiles(query: query, inContent: inContent)
        default:
            return ["error": "Unknown tool: \(name)"]
        }
    }
}
