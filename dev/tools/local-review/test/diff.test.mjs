import test from "node:test";
import assert from "node:assert/strict";
import { diffStats, parseDiff, reviewableLines } from "../lib/diff.mjs";
import { formatCodeSelection, formatReview, lineKey } from "../lib/format.mjs";

const sample = `diff --git a/app/index.tsx b/app/index.tsx
index 1111111..2222222 100644
--- a/app/index.tsx
+++ b/app/index.tsx
@@ -14,2 +14,3 @@
 const before = true
-const value = 1
+const value: string = 1
+console.log(value)
`;

test("unified diffを行番号付きで解析する", () => {
  const files = parseDiff(sample);
  assert.equal(files[0].path, "app/index.tsx");
  const lines = reviewableLines(files);
  assert.deepEqual(
    lines.map(({ kind, oldLine, newLine }) => ({ kind, oldLine, newLine })),
    [
      { kind: "context", oldLine: 14, newLine: 14 },
      { kind: "delete", oldLine: 15, newLine: null },
      { kind: "add", oldLine: null, newLine: 15 },
      { kind: "add", oldLine: null, newLine: 16 },
    ],
  );
});

test("AIへ渡しやすい一行形式にする", () => {
  const line = reviewableLines(parseDiff(sample))[2];
  const comments = new Map([[lineKey(line), { line, comment: "ここの型おかしい" }]]);
  assert.equal(formatReview(comments), "app/index.tsx line:15 ここの型おかしい");
});

test("削除行は削除前と明示する", () => {
  const line = reviewableLines(parseDiff(sample))[1];
  const comments = new Map([[lineKey(line), { line, comment: "不要か確認" }]]);
  assert.equal(formatReview(comments), "app/index.tsx line:15 (削除前) 不要か確認");
});

test("範囲コメントは開始行と終了行を出力する", () => {
  const lines = reviewableLines(parseDiff(sample));
  const comments = new Map([["range", {
    line: lines[2],
    endLine: lines[3],
    comment: "まとめて別の型にしてください",
  }]]);
  assert.equal(formatReview(comments), "app/index.tsx lines:15-16 まとめて別の型にしてください");
});

test("Visual modeのコピーではdiff記号を除去する", () => {
  const lines = reviewableLines(parseDiff(sample));
  assert.equal(
    formatCodeSelection(lines, { line: 2, column: 6 }, { line: 3, column: 10 }),
    'value: string = 1\nconsole.log',
  );
});

test("Visual modeは同じ行を1文字から選択できる", () => {
  const lines = reviewableLines(parseDiff(sample));
  assert.equal(
    formatCodeSelection(lines, { line: 2, column: 6 }, { line: 2, column: 10 }),
    "value",
  );
});

test("ファイル全体の追加・削除行数を集計する", () => {
  assert.deepEqual(diffStats(parseDiff(sample)), { additions: 2, deletions: 1 });
});

test("追加・削除・移動の種別を判定する", () => {
  const changed = parseDiff(`${sample}diff --git a/old.ts b/new.ts
similarity index 100%
rename from old.ts
rename to new.ts
diff --git a/added.ts b/added.ts
new file mode 100644
--- /dev/null
+++ b/added.ts
@@ -0,0 +1 @@
+new
diff --git a/deleted.ts b/deleted.ts
deleted file mode 100644
--- a/deleted.ts
+++ /dev/null
@@ -1 +0,0 @@
-old
`);
  assert.deepEqual(changed.map(({ path, status }) => ({ path, status })), [
    { path: "app/index.tsx", status: "modified" },
    { path: "new.ts", status: "renamed" },
    { path: "added.ts", status: "added" },
    { path: "deleted.ts", status: "deleted" },
  ]);
});
