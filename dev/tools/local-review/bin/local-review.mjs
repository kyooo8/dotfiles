#!/usr/bin/env node

import { execFileSync, spawnSync } from "node:child_process";
import process from "node:process";
import { diffStats, parseDiff, reviewableLines } from "../lib/diff.mjs";
import { formatCodeSelection, formatReview, lineKey } from "../lib/format.mjs";

const ESC = "\u001b[";
const foreground = (hex) => {
  const [red, green, blue] = hex.match(/[a-f\d]{2}/gi).map((value) => Number.parseInt(value, 16));
  return `${ESC}38;2;${red};${green};${blue}m`;
};
const background = (hex) => {
  const [red, green, blue] = hex.match(/[a-f\d]{2}/gi).map((value) => Number.parseInt(value, 16));
  return `${ESC}48;2;${red};${green};${blue}m`;
};

// Catppuccin Mocha
const colors = {
  reset: `${ESC}0m`,
  bold: `${ESC}1m`,
  base: `${background("1e1e2e")}${foreground("cdd6f4")}`,
  header: `${background("181825")}${foreground("cba6f7")}`,
  muted: `${background("1e1e2e")}${foreground("6c7086")}`,
  separator: `${background("1e1e2e")}${foreground("45475a")}`,
  file: `${background("313244")}${foreground("89b4fa")}`,
  hunk: `${background("313244")}${foreground("b4befe")}`,
  add: `${background("24352f")}${foreground("a6e3a1")}`,
  delete: `${background("3b2731")}${foreground("f38ba8")}`,
  comment: `${background("313244")}${foreground("f9e2af")}`,
  selection: `${background("45475a")}${foreground("cba6f7")}`,
};

if (process.argv.includes("--help") || process.argv.includes("-h")) {
  console.log(`local-review - local git diff reviewer

Usage:
  local-review          Open the interactive reviewer
  local-review --print  Print the current diff as parsed by local-review

Keys:
  Tab             Switch pane
  h/j/k/l         Move by character/line
  0/$             Start/end of line
  n/p             Next/previous file
  Enter           Open file / add a comment
  u               Expand context (3/10/30/all)
  v               Visual mode (select code)
  V               Mark file as viewed
  c               Add/edit a comment
  x               Delete the comment at the cursor
  y               Copy selection / all comments
  r               Reload git diff
  q               Quit`);
  process.exit(0);
}

function gitDiff(context = 3, path = null) {
  const pathspec = path ? ["--", path] : ["--"];
  try {
    const tracked = execFileSync("git", ["diff", "--find-renames", "--no-ext-diff", "--no-color", `--unified=${context}`, "HEAD", ...pathspec], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "pipe"],
    });
    return `${tracked}${untrackedDiff(context, path)}`;
  } catch (error) {
    const message = error.stderr?.toString() ?? "";
    if (/not a git repository/.test(message)) throw new Error("Gitリポジトリ内で実行してください。");
    // Initial repositories have no HEAD yet. Combine staged and unstaged changes.
    try {
      const staged = execFileSync("git", ["diff", "--cached", "--find-renames", "--no-color", `--unified=${context}`, ...pathspec], { encoding: "utf8" });
      const unstaged = execFileSync("git", ["diff", "--find-renames", "--no-color", `--unified=${context}`, ...pathspec], { encoding: "utf8" });
      return `${staged}${unstaged}${untrackedDiff(context, path)}`;
    } catch {
      throw new Error(message.trim() || "git diffを取得できませんでした。");
    }
  }
}

function untrackedDiff(context, selectedPath) {
  const output = execFileSync("git", ["ls-files", "--others", "--exclude-standard", "-z"], { encoding: "utf8" });
  const paths = output.split("\0").filter(Boolean).filter((path) => !selectedPath || path === selectedPath);
  return paths.map((path) => {
    try {
      return execFileSync("git", ["diff", "--no-index", "--no-color", `--unified=${context}`, "--", "/dev/null", path], {
        encoding: "utf8",
        stdio: ["ignore", "pipe", "pipe"],
      });
    } catch (error) {
      // git diff --no-index returns 1 when it successfully finds a difference.
      if (error.status === 1) return error.stdout?.toString() ?? "";
      throw error;
    }
  }).join("");
}

let files;
try {
  files = parseDiff(gitDiff());
} catch (error) {
  console.error(error.message);
  process.exit(1);
}

if (process.argv.includes("--print")) {
  for (const file of files) {
    console.log(`--- ${file.path}`);
    for (const line of file.lines) console.log(line.text);
  }
  process.exit(0);
}

if (!process.stdin.isTTY || !process.stdout.isTTY) {
  console.error("対話モードにはTTYが必要です。内容確認だけなら --print を使えます。");
  process.exit(1);
}

let selectedFileIndex = 0;
let detailFile = files[0] ?? null;
let lines = detailFile ? reviewableLines([detailFile]) : [];
let cursor = 0;
let offset = 0;
let fileOffset = 0;
let focus = "files";
const contextOptions = [3, 10, 30, 999999];
let contextIndex = 0;
let selectionAnchor = null;
let visualColumn = 0;
let commentEditor = null;
let status = files.length ? "j/kでファイル選択、Enterで差分へ移動" : "差分がありません";
const comments = new Map();
const viewedFiles = new Set();

process.stdin.setEncoding("utf8");
process.stdin.setRawMode(true);
process.stdin.resume();
process.stdout.write(`${ESC}?1049h${ESC}?25l${colors.base}${ESC}2J`);

function cleanup() {
  process.stdin.setRawMode(false);
  process.stdin.pause();
  process.stdout.write(`${colors.reset}${ESC}?25h${ESC}?1049l`);
}

function render() {
  const height = Math.max(4, process.stdout.rows ?? 24);
  const width = Math.max(20, process.stdout.columns ?? 80);
  const bodyHeight = height - 3;
  const rows = buildRows();
  const selectedKey = lines[cursor] ? lineKey(lines[cursor]) : null;
  const selectedRow = Math.max(0, rows.findIndex((row) => row.type === "code" && lineKey(row.line) === selectedKey));
  const editorRow = rows.findIndex((row) => row.type === "editorHelp");
  const revealRow = editorRow >= 0 ? editorRow : selectedRow;
  if (focus === "diff" && selectedRow < offset) offset = selectedRow;
  if (focus === "diff" && revealRow >= offset + bodyHeight) offset = revealRow - bodyHeight + 1;
  offset = Math.min(offset, Math.max(0, rows.length - bodyHeight));
  if (selectedFileIndex < fileOffset) fileOffset = selectedFileIndex;
  if (selectedFileIndex >= fileOffset + bodyHeight) fileOffset = selectedFileIndex - bodyHeight + 1;

  const out = [`${ESC}?2026h${ESC}H`];
  const stats = diffStats(files);
  const contextLabel = contextOptions[contextIndex] === 999999 ? "全体" : `${contextOptions[contextIndex]}行`;
  out.push(`${fitStyled(` Files changed  ${files.length} files  +${stats.additions} -${stats.deletions}  ${viewedFiles.size}/${files.length} viewed  ${comments.size} comments  context:${contextLabel}`, width, `${colors.header}${colors.bold}`)}\n`);

  const sidebarWidth = width >= 70 ? Math.min(38, Math.max(26, Math.floor(width * 0.32))) : Math.min(22, Math.floor(width * 0.4));
  const detailWidth = Math.max(1, width - sidebarWidth - 1);
  const visibleRows = rows.slice(offset, offset + bodyHeight);
  for (let rowIndex = 0; rowIndex < bodyHeight; rowIndex += 1) {
    const fileIndex = fileOffset + rowIndex;
    const sidebar = renderFileEntry(files[fileIndex], fileIndex, sidebarWidth);
    const detail = renderDetailRow(visibleRows[rowIndex], selectedKey, detailWidth);
    out.push(`${sidebar}${colors.separator}│${colors.reset}${detail}\n`);
  }
  const help = commentEditor
    ? " コメント入力  Enter 保存  Esc キャンセル  ←/→ カーソル  Backspace 削除"
    : " Tab ペイン  h/j/k/l 移動  0/$ 行端  v Visual  y コピー  c コメント  V Viewed  q 終了";
  out.push(`${fitStyled(help, width, colors.muted)}\n`);
  out.push(`${fitStyled(` ${status}`, width)}${ESC}?2026l`);
  process.stdout.write(out.join(""));
}

function buildRows() {
  const rows = [];
  if (detailFile) {
    rows.push({ type: "detailHeader", file: detailFile });
    for (const rawLine of detailFile.lines) {
      const line = { ...rawLine, path: detailFile.path };
      if (line.kind === "hunk") {
        rows.push({ type: "hunk", line });
      } else if (line.kind === "meta") {
        if (!line.text.startsWith("index ") && !line.text.startsWith("--- ") && !line.text.startsWith("+++ ")) {
          rows.push({ type: "meta", line });
        }
      } else {
        rows.push({ type: "code", line });
        for (const review of commentsEndingAt(line)) {
          rows.push({ type: "comment", comment: review.comment, review });
        }
        if (commentEditor && lineKey(commentEditor.endLine) === lineKey(line)) {
          rows.push({ type: "editorTop" }, { type: "editorInput" }, { type: "editorHelp" });
        }
      }
    }
  }
  return rows;
}

function reviewRange(review) {
  const start = lines.findIndex((line) => lineKey(line) === lineKey(review.line));
  const endLine = review.endLine ?? review.line;
  const end = lines.findIndex((line) => lineKey(line) === lineKey(endLine));
  return start === -1 || end === -1 ? null : [Math.min(start, end), Math.max(start, end)];
}

function commentAtIndex(index) {
  if (index < 0) return null;
  for (const [key, review] of comments) {
    const range = reviewRange(review);
    if (range && index >= range[0] && index <= range[1]) return { key, review };
  }
  return null;
}

function commentsEndingAt(line) {
  return [...comments.values()].filter((review) => {
    const endLine = review.endLine ?? review.line;
    return lineKey(endLine) === lineKey(line);
  });
}

function selectedLines() {
  if (!lines[cursor]) return null;
  if (selectionAnchor === null) {
    const existing = commentAtIndex(cursor);
    if (existing) return { ...existing, start: reviewRange(existing.review)[0], end: reviewRange(existing.review)[1] };
    return { key: lineKey(lines[cursor]), review: null, start: cursor, end: cursor };
  }
  const start = Math.min(selectionAnchor.line, cursor);
  const end = Math.max(selectionAnchor.line, cursor);
  const key = start === end ? lineKey(lines[start]) : `${lineKey(lines[start])}..${lineKey(lines[end])}`;
  return { key, review: comments.get(key) ?? null, start, end };
}

function renderFileEntry(file, index, width) {
  if (!file) return fitStyled("", width);
  const active = index === selectedFileIndex;
  const additions = file.lines.filter((line) => line.kind === "add").length;
  const deletions = file.lines.filter((line) => line.kind === "delete").length;
  const kind = { added: "追加", deleted: "削除", renamed: "移動", modified: "変更" }[file.status] ?? "変更";
  const viewed = viewedFiles.has(file.path) ? "✓" : " ";
  const prefix = `${active ? "▶" : " "}${viewed} ${kind} `;
  const stats = ` +${additions} -${deletions}`;
  const nameWidth = Math.max(1, width - plainLength(prefix) - plainLength(stats));
  const label = `${prefix}${padDisplay(truncate(file.path, nameWidth), nameWidth)}${stats}`;
  const style = active ? (focus === "files" ? colors.selection : colors.file) : colors.base;
  return fitStyled(label, width, style);
}

function renderDetailRow(row, selectedKey, width) {
  if (!row) return fitStyled("", width);
  if (row.type === "detailHeader") {
    const additions = row.file.lines.filter((line) => line.kind === "add").length;
    const deletions = row.file.lines.filter((line) => line.kind === "delete").length;
    const kind = { added: "追加", deleted: "削除", renamed: "移動", modified: "変更" }[row.file.status] ?? "変更";
    const path = row.file.status === "renamed" && row.file.oldPath
      ? `${row.file.oldPath} → ${row.file.path}`
      : row.file.path;
    return fitStyled(` ${kind} ${path}  +${additions} -${deletions}`, width, colors.file);
  }
  if (row.type === "hunk") return fitStyled(` ${row.line.text}`, width, colors.hunk);
  if (row.type === "meta") return fitStyled(` ${row.line.text}`, width, colors.muted);
  if (row.type === "comment") {
    const endLine = row.review.endLine ?? row.review.line;
    const start = row.review.line.newLine ?? row.review.line.oldLine;
    const end = endLine.newLine ?? endLine.oldLine;
    const range = start === end ? `${start}` : `${start}-${end}`;
    return fitStyled(`        │ 💬 ${range}: ${row.comment}`, width, colors.comment);
  }
  if (row.type === "editorTop") return fitStyled("        ╭─ コメント", width, colors.comment);
  if (row.type === "editorInput") return renderCommentInput(width);
  if (row.type === "editorHelp") return fitStyled("        ╰─ Enter 保存  Esc キャンセル", width, colors.comment);
  const line = row.line;
  const active = lineKey(line) === selectedKey;
  const index = lines.findIndex((candidate) => lineKey(candidate) === lineKey(line));
  const oldNumber = String(line.oldLine ?? "").padStart(4);
  const newNumber = String(line.newLine ?? "").padStart(4);
  const mark = commentAtIndex(index) ? "●" : " ";
  const selectedLine = selectionAnchor !== null && index >= Math.min(selectionAnchor.line, cursor) && index <= Math.max(selectionAnchor.line, cursor);
  const prefix = `${selectedLine ? "┃" : active && focus === "diff" ? "▶" : " "}${mark}${oldNumber} ${newNumber} │`;
  const style = line.kind === "add" ? colors.add : line.kind === "delete" ? colors.delete : colors.base;
  return renderCodeLine(line, index, prefix, width, style, active);
}

function renderCodeLine(line, index, prefix, width, baseStyle, active) {
  const sign = line.text[0] ?? " ";
  const characters = [...line.text.slice(1)];
  const available = Math.max(0, width - plainLength(prefix) - displayWidth(sign));
  const range = selectedCharacterRange(index, characters.length);
  let output = `${active && focus === "diff" ? colors.bold : ""}${baseStyle}${prefix}${sign}`;
  let used = 0;
  let currentStyle = baseStyle;
  let viewStart = 0;
  if (available > 0 && active && focus === "diff" && visualColumn < characters.length) {
    let cursorWidth = 0;
    for (let column = 0; column <= visualColumn; column += 1) cursorWidth += displayWidth(characters[column]);
    if (cursorWidth > available) {
      let remaining = Math.max(1, available - 1);
      viewStart = visualColumn;
      while (viewStart > 0 && displayWidth(characters[viewStart - 1]) <= remaining) {
        remaining -= displayWidth(characters[viewStart - 1]);
        viewStart -= 1;
      }
      output += "‹";
      used = 1;
    }
  }
  for (let column = viewStart; column < characters.length; column += 1) {
    const character = characters[column];
    const characterWidth = displayWidth(character);
    if (used + characterWidth > available) break;
    const style = range && column >= range[0] && column <= range[1] ? colors.selection : baseStyle;
    if (style !== currentStyle) {
      output += style;
      currentStyle = style;
    }
    output += character;
    used += characterWidth;
  }
  const occupied = plainLength(prefix) + displayWidth(sign) + used;
  output += `${baseStyle}${" ".repeat(Math.max(0, width - occupied))}${colors.reset}`;
  return output;
}

function selectedCharacterRange(lineIndex, length) {
  if (length === 0 || focus !== "diff") return null;
  const cursorPosition = { line: cursor, column: visualColumn };
  if (selectionAnchor === null) return lineIndex === cursor ? [visualColumn, visualColumn] : null;
  const [start, end] = comparePosition(selectionAnchor, cursorPosition) <= 0
    ? [selectionAnchor, cursorPosition]
    : [cursorPosition, selectionAnchor];
  if (lineIndex < start.line || lineIndex > end.line) return null;
  return [lineIndex === start.line ? start.column : 0, lineIndex === end.line ? end.column : length - 1];
}

function comparePosition(left, right) {
  return left.line === right.line ? left.column - right.column : left.line - right.line;
}

function fitStyled(content, width, style = colors.base) {
  const clipped = truncate(content, width);
  const padding = " ".repeat(Math.max(0, width - plainLength(clipped)));
  return `${style}${clipped}${padding}${colors.reset}`;
}

function padDisplay(value, width) {
  return `${value}${" ".repeat(Math.max(0, width - plainLength(value)))}`;
}

function plainLength(value) {
  return displayWidth(value.replace(/\u001b\[[0-9;?]*[A-Za-z]/g, ""));
}

function truncate(value, width) {
  if (width <= 0) return "";
  if (displayWidth(value) <= width) return value;
  let result = "";
  let used = 0;
  for (const character of value) {
    const characterWidth = displayWidth(character);
    if (used + characterWidth > width - 1) break;
    result += character;
    used += characterWidth;
  }
  return `${result}…`;
}

function displayWidth(value) {
  let width = 0;
  for (const character of value) {
    const codePoint = character.codePointAt(0);
    // Combining marks occupy no terminal cell. Most CJK and emoji use two.
    if (/\p{Mark}/u.test(character)) continue;
    width += (
      codePoint >= 0x1100 &&
      (codePoint <= 0x115f || codePoint === 0x2329 || codePoint === 0x232a ||
        (codePoint >= 0x2e80 && codePoint <= 0xa4cf) ||
        (codePoint >= 0xac00 && codePoint <= 0xd7a3) ||
        (codePoint >= 0xf900 && codePoint <= 0xfaff) ||
        (codePoint >= 0xfe10 && codePoint <= 0xfe6f) ||
        (codePoint >= 0xff00 && codePoint <= 0xff60) ||
        (codePoint >= 0x1f300 && codePoint <= 0x1faff))
    ) ? 2 : 1;
  }
  return width;
}

function startComment() {
  const target = selectedLines();
  if (!target) return;
  const selected = lines.slice(target.start, target.end + 1);
  const sides = new Set(selected.map((line) => line.newLine === null ? "old" : "new"));
  if (sides.size > 1) {
    status = "削除行と追加行をまたぐ範囲にはコメントできません";
    return;
  }
  const line = selected[0];
  const endLine = selected.at(-1);
  const existing = target.review?.comment ?? "";
  commentEditor = {
    target,
    line,
    endLine,
    buffer: existing,
    cursor: [...existing].length,
  };
  selectionAnchor = null;
  status = existing ? "コメントを編集中です" : "コメントを入力してください";
}

function finishComment() {
  const answer = commentEditor.buffer.trim();
  const existing = commentEditor.target.review?.comment ?? "";
  if (answer) {
    comments.set(commentEditor.target.key, {
      line: commentEditor.line,
      endLine: commentEditor.endLine,
      comment: answer,
    });
    status = existing ? "コメントを更新しました" : "コメントを保存しました";
  } else {
    status = existing ? "変更しませんでした" : "空のコメントは保存しません";
  }
  commentEditor = null;
}

function renderCommentInput(width) {
  const prefix = "        │ ";
  const available = Math.max(1, width - displayWidth(prefix));
  const characters = [...commentEditor.buffer];
  let start = 0;
  while (start < commentEditor.cursor) {
    const beforeCursor = displayWidth(characters.slice(start, commentEditor.cursor).join(""));
    const cursorWidth = commentEditor.cursor < characters.length ? displayWidth(characters[commentEditor.cursor]) : 1;
    if ((start > 0 ? 1 : 0) + beforeCursor + cursorWidth <= available) break;
    start += 1;
  }
  let output = `${colors.comment}${prefix}`;
  let used = 0;
  if (start > 0) {
    output += "‹";
    used = 1;
  }
  for (let index = start; index < characters.length; index += 1) {
    const character = characters[index];
    const characterWidth = displayWidth(character);
    if (used + characterWidth > available) break;
    output += index === commentEditor.cursor
      ? `${colors.selection}${character}${colors.comment}`
      : character;
    used += characterWidth;
  }
  if (commentEditor.cursor === characters.length && used < available) {
    output += `${colors.selection} ${colors.comment}`;
    used += 1;
  }
  output += `${" ".repeat(Math.max(0, available - used))}${colors.reset}`;
  return output;
}

function copyReview() {
  const review = formatReview(comments);
  if (!review) {
    status = "コピーするコメントがありません";
    return;
  }
  if (copyToClipboard(review)) {
    status = `${comments.size}件のレビューをコピーしました`;
  } else {
    status = "クリップボードへのコピーに失敗しました (pbcopy/wl-copy/xclip)";
  }
}

function copySelection() {
  const cursorPosition = { line: cursor, column: visualColumn };
  const code = formatCodeSelection(lines, selectionAnchor, cursorPosition);
  const start = Math.min(selectionAnchor.line, cursor);
  const end = Math.max(selectionAnchor.line, cursor);
  if (copyToClipboard(code)) {
    status = `${end - start + 1}行のコードをコピーしました`;
  } else {
    status = "クリップボードへのコピーに失敗しました (pbcopy/wl-copy/xclip)";
  }
  selectionAnchor = null;
}

function copyToClipboard(text) {
  const candidates = process.platform === "darwin"
    ? [["pbcopy", []]]
    : [["wl-copy", []], ["xclip", ["-selection", "clipboard"]]];
  for (const [command, args] of candidates) {
    const result = spawnSync(command, args, { input: text, encoding: "utf8" });
    if (!result.error && result.status === 0) {
      return true;
    }
  }
  return false;
}

function reload() {
  try {
    const selectedPath = files[selectedFileIndex]?.path;
    files = parseDiff(gitDiff());
    selectedFileIndex = Math.max(0, files.findIndex((file) => file.path === selectedPath));
    loadDetail(false);
    status = "差分を再読込しました";
  } catch (error) {
    status = error.message;
  }
}

function loadDetail(resetCursor = true) {
  const previousKey = lines[cursor] ? lineKey(lines[cursor]) : null;
  const selected = files[selectedFileIndex];
  if (!selected) {
    detailFile = null;
    lines = [];
    cursor = 0;
    return;
  }
  const expanded = parseDiff(gitDiff(contextOptions[contextIndex], selected.path));
  detailFile = expanded.find((file) => file.path === selected.path) ?? expanded[0] ?? selected;
  lines = reviewableLines([detailFile]);
  const preservedIndex = previousKey ? lines.findIndex((line) => lineKey(line) === previousKey) : -1;
  cursor = resetCursor ? 0 : preservedIndex >= 0 ? preservedIndex : Math.min(cursor, Math.max(0, lines.length - 1));
  selectionAnchor = null;
  clampVisualColumn();
  offset = 0;
}

function selectFile(index) {
  const next = Math.max(0, Math.min(files.length - 1, index));
  if (next === selectedFileIndex) return;
  selectedFileIndex = next;
  loadDetail();
  status = `${files[next].path} を表示しています`;
}

function cycleContext() {
  contextIndex = (contextIndex + 1) % contextOptions.length;
  loadDetail(false);
  const context = contextOptions[contextIndex];
  status = context === 999999 ? "ファイル全体を表示します" : `変更箇所の前後${context}行を表示します`;
}

function clampVisualColumn() {
  const length = lines[cursor] ? [...lines[cursor].text.slice(1)].length : 0;
  visualColumn = Math.max(0, Math.min(visualColumn, Math.max(0, length - 1)));
}

let handlingInput = false;
const inputQueue = [];

function handleCommentKey(key) {
  const characters = [...commentEditor.buffer];
  if (key === "\r" || key === "\n") {
    finishComment();
  } else if (key === "\u001b" || key === "\u0003") {
    commentEditor = null;
    status = "コメント入力をキャンセルしました";
  } else if (key === "\u001b[D" || key === "\u0002") {
    commentEditor.cursor = Math.max(0, commentEditor.cursor - 1);
  } else if (key === "\u001b[C" || key === "\u0006") {
    commentEditor.cursor = Math.min(characters.length, commentEditor.cursor + 1);
  } else if (key === "\u0001") {
    commentEditor.cursor = 0;
  } else if (key === "\u0005") {
    commentEditor.cursor = characters.length;
  } else if (key === "\u0015") {
    commentEditor.buffer = "";
    commentEditor.cursor = 0;
  } else if ((key === "\u007f" || key === "\b") && commentEditor.cursor > 0) {
    characters.splice(commentEditor.cursor - 1, 1);
    commentEditor.cursor -= 1;
    commentEditor.buffer = characters.join("");
  } else if (key >= " " && key !== "\u007f") {
    characters.splice(commentEditor.cursor, 0, key);
    commentEditor.cursor += 1;
    commentEditor.buffer = characters.join("");
  }
}

function splitKeys(chunk) {
  const keys = [];
  for (let index = 0; index < chunk.length;) {
    const arrow = chunk.slice(index).match(/^\u001b\[[ABCD]/)?.[0];
    if (arrow) {
      keys.push(arrow);
      index += arrow.length;
    } else {
      const codePoint = chunk.codePointAt(index);
      const key = String.fromCodePoint(codePoint);
      keys.push(key);
      index += key.length;
    }
  }
  return keys;
}

async function handleKey(key) {
  if (commentEditor) {
    handleCommentKey(key);
    render();
    return;
  }
  if (key === "q" || key === "\u0003") {
    cleanup();
    process.exit(0);
  } else if (key === "j" || key === "\u001b[B") {
    if (focus === "files") selectFile(selectedFileIndex + 1);
    else {
      cursor = Math.min(Math.max(0, lines.length - 1), cursor + 1);
      clampVisualColumn();
    }
  } else if (key === "k" || key === "\u001b[A") {
    if (focus === "files") selectFile(selectedFileIndex - 1);
    else {
      cursor = Math.max(0, cursor - 1);
      clampVisualColumn();
    }
  } else if (key === "n") {
    selectFile(selectedFileIndex + 1);
  } else if (key === "p") {
    selectFile(selectedFileIndex - 1);
  } else if (key === "\t") {
    focus = focus === "files" ? "diff" : "files";
  } else if (key === "h" || key === "\u001b[D") {
    if (focus === "diff") visualColumn = Math.max(0, visualColumn - 1);
  } else if (key === "l" || key === "\u001b[C") {
    if (focus === "files") focus = "diff";
    else {
      visualColumn += 1;
      clampVisualColumn();
    }
  } else if (key === "0" && focus === "diff") {
    visualColumn = 0;
  } else if (key === "$" && focus === "diff" && lines[cursor]) {
    visualColumn = Math.max(0, [...lines[cursor].text.slice(1)].length - 1);
  } else if (key === "\r" && focus === "files") {
    focus = "diff";
    status = "差分ペインへ移動しました";
  } else if (key === "v" && focus === "diff" && lines[cursor]) {
    if (selectionAnchor === null) {
      selectionAnchor = { line: cursor, column: visualColumn };
      status = "VISUAL: h/j/k/lで1文字ずつ選択、yでコピー、cでコメント、v/Escで解除";
    } else {
      selectionAnchor = null;
      status = "Visual modeを終了しました";
    }
  } else if (key === "\u001b" && selectionAnchor !== null) {
    selectionAnchor = null;
    status = "Visual modeを終了しました";
  } else if ((key === "c" || key === "\r") && focus === "diff") {
    startComment();
  } else if (key === "x" && focus === "diff" && lines[cursor]) {
    const target = selectedLines();
    if (target?.review) {
      comments.delete(target.key);
      status = "コメントを削除しました";
    } else {
      status = "この位置にコメントはありません";
    }
    selectionAnchor = null;
  } else if (key === "V" && files[selectedFileIndex]) {
    const path = files[selectedFileIndex].path;
    if (viewedFiles.has(path)) {
      viewedFiles.delete(path);
      status = `${path} をNot viewedに戻しました`;
    } else {
      viewedFiles.add(path);
      status = `${path} をViewedにしました`;
    }
  } else if (key === "y") {
    if (selectionAnchor !== null && focus === "diff") copySelection();
    else copyReview();
  } else if (key === "u") {
    cycleContext();
  } else if (key === "r") {
    reload();
  }
  render();
}

process.stdin.on("data", async (chunk) => {
  const incoming = splitKeys(chunk);
  if (commentEditor) {
    let index = 0;
    while (index < incoming.length && commentEditor) {
      handleCommentKey(incoming[index]);
      index += 1;
    }
    render();
    if (index === incoming.length) return;
    inputQueue.push(...incoming.slice(index));
  } else {
    inputQueue.push(...incoming);
  }
  if (handlingInput) return;
  handlingInput = true;
  while (inputQueue.length > 0) {
    await handleKey(inputQueue.shift());
  }
  handlingInput = false;
});

process.stdout.on("resize", render);
process.on("SIGINT", () => { cleanup(); process.exit(130); });
process.on("SIGTERM", () => { cleanup(); process.exit(0); });
render();
