export function lineKey(line) {
  const side = line.newLine === null ? "old" : "new";
  const number = line.newLine ?? line.oldLine;
  return `${line.path}:${side}:${number}`;
}

export function formatReview(comments) {
  if (comments.size === 0) return "";

  return [...comments.values()]
    .map(({ line, endLine, comment }) => {
      const lastLine = endLine ?? line;
      const number = line.newLine ?? line.oldLine;
      const lastNumber = lastLine.newLine ?? lastLine.oldLine;
      const isRange = lineKey(line) !== lineKey(lastLine);
      const location = isRange ? `lines:${number}-${lastNumber}` : `line:${number}`;
      const suffix = line.newLine === null ? " (削除前)" : "";
      return `${line.path} ${location}${suffix} ${comment.trim()}`;
    })
    .join("\n");
}

export function formatCodeSelection(lines, anchor, cursor) {
  const [start, end] = comparePosition(anchor, cursor) <= 0 ? [anchor, cursor] : [cursor, anchor];
  return lines.slice(start.line, end.line + 1).map((line, offset) => {
    const characters = [...line.text.slice(1)];
    const lineIndex = start.line + offset;
    const from = lineIndex === start.line ? start.column : 0;
    const to = lineIndex === end.line ? end.column + 1 : characters.length;
    return characters.slice(from, to).join("");
  }).join("\n");
}

function comparePosition(left, right) {
  return left.line === right.line ? left.column - right.column : left.line - right.line;
}
