export function parseDiff(text) {
  const files = [];
  let file = null;
  let oldLine = null;
  let newLine = null;

  for (const textLine of text.split("\n")) {
    if (textLine.startsWith("diff --git ")) {
      const paths = textLine.match(/^diff --git a\/(.+) b\/(.+)$/);
      file = {
        path: paths?.[2] ?? "",
        oldPath: paths?.[1] ?? "",
        status: "modified",
        lines: [],
      };
      files.push(file);
      oldLine = null;
      newLine = null;
      continue;
    }

    if (!file) continue;

    if (textLine.startsWith("+++ ")) {
      const rawPath = textLine.slice(4);
      file.path = rawPath === "/dev/null" ? file.path : stripPrefix(rawPath);
      file.lines.push(meta(textLine));
      continue;
    }

    if (textLine.startsWith("--- ")) {
      const rawPath = textLine.slice(4);
      if (rawPath !== "/dev/null") {
        file.oldPath = stripPrefix(rawPath);
        if (!file.path) file.path = file.oldPath;
      }
      file.lines.push(meta(textLine));
      continue;
    }

    if (textLine.startsWith("new file mode ")) file.status = "added";
    if (textLine.startsWith("deleted file mode ")) file.status = "deleted";
    if (textLine.startsWith("rename from ")) {
      file.status = "renamed";
      file.oldPath = textLine.slice("rename from ".length);
    }
    if (textLine.startsWith("rename to ")) {
      file.status = "renamed";
      file.path = textLine.slice("rename to ".length);
    }

    const header = textLine.match(/^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@/);
    if (header) {
      oldLine = Number(header[1]);
      newLine = Number(header[2]);
      file.lines.push({ ...meta(textLine), kind: "hunk" });
      continue;
    }

    if (oldLine === null || newLine === null) {
      if (
        textLine.startsWith("index ") ||
        textLine.startsWith("new file ") ||
        textLine.startsWith("deleted file ") ||
        textLine.startsWith("similarity index ") ||
        textLine.startsWith("rename from ") ||
        textLine.startsWith("rename to ") ||
        textLine === "\\ No newline at end of file"
      ) {
        file.lines.push(meta(textLine));
      }
      continue;
    }

    if (textLine.startsWith("+")) {
      file.lines.push({ kind: "add", text: textLine, oldLine: null, newLine });
      newLine += 1;
    } else if (textLine.startsWith("-")) {
      file.lines.push({ kind: "delete", text: textLine, oldLine, newLine: null });
      oldLine += 1;
    } else if (textLine.startsWith(" ")) {
      file.lines.push({ kind: "context", text: textLine, oldLine, newLine });
      oldLine += 1;
      newLine += 1;
    } else if (textLine === "\\ No newline at end of file") {
      file.lines.push(meta(textLine));
    }
  }

  return files.filter((entry) => entry.path);
}

function stripPrefix(path) {
  return path.startsWith("a/") || path.startsWith("b/") ? path.slice(2) : path;
}

function meta(text) {
  return { kind: "meta", text, oldLine: null, newLine: null };
}

export function reviewableLines(files) {
  return files.flatMap((file) =>
    file.lines
      .map((line) => ({ ...line, path: file.path }))
      .filter((line) => line.kind === "add" || line.kind === "delete" || line.kind === "context"),
  );
}

export function diffStats(files) {
  return files.reduce(
    (stats, file) => {
      stats.additions += file.lines.filter((line) => line.kind === "add").length;
      stats.deletions += file.lines.filter((line) => line.kind === "delete").length;
      return stats;
    },
    { additions: 0, deletions: 0 },
  );
}
