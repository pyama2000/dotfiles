// エージェントが読む文書かどうかを、パスで見分ける。形の決まりと助詞の繰り返しは、人が読む文書だけで見る。
// rules/の直下の.jsはtextlintが全部ルールとして読むので、ルールではないこのファイルはlib/に置く。
const path = require("node:path");
const agentDir = /\/(?:skills|\.claude[^/]*|\.codex|dotfiles\/agents)\//;
const agentFile = /^(?:SKILL|AGENTS|CLAUDE|MEMORY|team-brief|(?:worker-(?:spec|report|feedback|plan|commit)|reviewer-(?:spec|brief)|codex-review|team-report).*|(?:spec-review|to-lead|from-lead|lead-note)-.*)\.md$/;
// ほかでも使われる名前は、チームの共有ディレクトリの中にあるときだけ外す。
const teamDir = /\/(?:\.?team|[^/]*-team)\//;
const teamFile = /^(?:approval|ja-report|(?:review|ja-review)-.*|stage.*-(?:report|plan)|pause-note.*)\.md$/;
module.exports = (filePath) => {
  const file = path.resolve(filePath || "");
  const name = path.basename(file);
  return agentDir.test(file) || agentFile.test(name) || (teamDir.test(file) && teamFile.test(name));
};
