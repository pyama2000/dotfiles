// 利用者のレビューで決まったMarkdownの形: リンクの前後の空白、括弧の内側のリンク、箇条書きの項目の句点。
// 形を見るのは人が読む文書だけ。
const path = require("node:path");
const isForAgents = require("./lib/is-for-agents.js");
module.exports = (context) => {
  const { Syntax, RuleError, report, getSource, locator, getFilePath } = context;
  const file = path.resolve(getFilePath() || "");
  if (isForAgents(file)) return {};
  // リンクに接してよい文字: 空白と行の端のほか、前は開き括弧や区切り、後ろは句読点や閉じ括弧。
  // 「/」と「-」は、`[HTTP](…)/2` のように1つの語がリンクの外へ続く形なので認める。
  const before = /[\s(（「『|*_・:：/-]/;
  const after = /[\s。、，．,.:：;)）」』|*_・/-]/;
  const isListing = /\/(index|log)\.md$/.test(file); // OKFの目次と変更の記録は、項目を文で書く形式
  const complain = (node, message) => report(node, new RuleError(message, { padding: locator.at(0) }));
  return {
    [Syntax.Link](node) {
      if (!getSource(node).startsWith("[")) return; // 裸のURL
      const doc = context.getSource();
      const prev = doc[node.range[0] - 1] || "\n";
      const next = doc[node.range[1]] || "\n";
      if (/[(（]/.test(prev) && /[)）]/.test(next)) {
        complain(node, "リンクだけを括弧の内側に置いています。リンクを文の中に出してください。");
        return;
      }
      if (!before.test(prev)) complain(node, "リンクの前に半角の空白がありません。");
      if (!after.test(next)) complain(node, "リンクの後ろに半角の空白がありません。");
    },
    // 見るのは項目の最初の段落だけ。字下げした2つ目以降の段落は、項目を説明する文章として句点を認める。
    [Syntax.ListItem](node) {
      const paragraph = node.children.find((child) => child.type === Syntax.Paragraph);
      if (isListing || !paragraph) return;
      const text = getSource(paragraph).replace(/`[^`]*`/g, "x").trim();
      if (/。(?!$)/.test(text)) complain(paragraph, "箇条書きの項目に文が2つ以上あります。最初の1文を項目にし、残りは子の項目か箇条書きの外の文に分けてください。");
      else if (text.endsWith("。")) complain(paragraph, "箇条書きの項目の末尾に句点があります。");
    },
  };
};
