// 利用者のレビューで指摘された語のうち、文脈で意味が変わるもの。意味を確かめるよう促すだけで、自動の置き換えは付けない。
// needs: 同じ文にこの語があるときだけ検出する。needsDoc: 文書のどこかにあればよい。not: 同じ文にあれば検出しない。
// before: 語の直前 (リンク先を除いた同じ行) がこの形のときだけ検出する。
const web = /HTTP|API|CDN|Fastly|VCL|NGWAF|ALB|リクエスト|ステータス|キャッシュ|オリジン|(?<![0-9A-Za-z])[1-5](?:[0-9]{2}|xx)(?![0-9])/;
const added = /(?:条件|ルール|行|列|項目|設定|節|文|ファイル|鍵|権限|ポリシー|許可|機能|モード|アドレス|バージョン|リンク|説明|ページ|図|名前|タグ|ヘッダー|パラメータ|エントリー|パーティション|組み合わせ)(?: ?\([^()]*\))?[)`\s]*を\s*$/;
const words = [
  { word: /(?:取得した応答を保存したもの|(?:保存|キャッシュ)した応答)/g, note: "HTTPのレスポンスを保存したものなら「キャッシュ」と書く。ほかの意味ならそのままでよい" },
  { word: /(?<!保存した|キャッシュした|取得した)応答(?!し|す[るれ]|せ|さ[せれ]|時間|性|不能|速度)|取得した応答(?!を保存)/g, note: "HTTPやAPIが返すものなら「レスポンス」と書く。ほかの意味ならそのままでよい", needs: web, not: /ICMP|ping|DNS|TCP|問い合わせ/i },
  { word: /指紋/g, note: "クライアントを見分ける値なら「フィンガープリント」と書く。生体認証の意味ならそのままでよい", needs: /TLS|JA[34]|HTTP|クライアント|リクエスト|アクセス|ブラウザ/, not: /認証|生体|センサ|スキャン/ },
  { word: /(?<![0-9A-Za-z.,])[1-5][0-9]{2}の行(?![数為動政列])/g, note: "HTTPのログの意味なら「ステータスコードが〜のリクエストのログ」と書く。表やファイルの行ならそのままでよい", needs: /ステータスコード|レスポンス|リクエスト|アクセスログ|response_status|HTTP/, not: /表の|ファイル|CSV|(?:ID|番号|値|件数)が ?[1-5][0-9]{2}の行/ },
  { word: /遮断(?!器)/g, note: "リクエストを止める意味なら「ブロック」と書き、何が何をブロックするかを書く。通信や電力の意味ならそのままでよい", needs: /リクエスト|アクセス|ボット|クローラー|WAF|VCL|攻撃|User-Agent|IPアドレス|フィンガープリント|Chrome|ルール|判定|リスト|レート制限|(?<![0-9])4[0-9]{2}(?![0-9])/, needsDoc: /WAF|VCL/, not: /通信|回線|接続|ネットワーク|電源|電力|供給/ },
  { word: /足(?:す|し(?!算|合|引)|さ(?=[なずれ])|せ(?=[るまば]))/g, note: "追加の意味なら「追加する」と書く。計算の意味ならそのままでよい", before: added, not: /合計|総数|総和|計算|求め|足し算/ },
  { word: /(?<![\p{Script=Han}0-9０-９うくぐすつぬぶむるただいなの])人が/gu, note: "手で行う操作の意味なら「手動で」と書くか、担当者を書く。ほかの意味ならそのままでよい", needs: /(?=.*(?:値(?!札|段|引)|ARN|(?<![A-Za-z])ID(?![A-Za-z])|キー(?!ボード|ワード)|トークン|パスワード|変数|シークレット|CLI|コンソール|Terraform|`)).*人が[^。、うくぐすつぬぶむるただ]{0,25}(?:(?:入力|発行|登録|設定|作成|実行|削除|更新|追加|適用|反映|コピー)(?:し|する)|(?:(?<!受け|取り|差し|仕|手|申し)入れ|書き換え)る?|書き込[みむ]|作[りる]|(?<!取り|打ち)消[しす]|貼[りる])(?:まし?[すた]|ので|ため|$|[)）」|])/, not: /AI|エージェント|自動|機械/ },
  { word: /(?<!\p{Script=Han})別名(?!義|保存|で(?:保存|開|呼|す|あ)|と(?:して|呼))/gu, note: "AWSなどの機能の名前なら「エイリアス」と書く。ほかの意味ならそのままでよい", needs: /KMS|Lambda|ALB|CloudFront|Route ?53|AWS|IAM|alias\/|別名(?:は|を)? ?`[^`\/]*\.(?:com|net|org|jp|io|dev|me)`/, not: /CNAME|(?:申請|担当|利用)者の別名|ユーザーの別名|社員の別名/ },
  { word: /一時的に覚え(?=ます|る|てい)/g, note: "システムが値を一定の時間持つ意味なら「一時的に保存する」か「キャッシュする」と書く。ほかの意味ならそのままでよい", needs: /(?:サーバー|サービス|ブラウザ|クライアント|プロセス|プロキシ|CDN|DNS|リゾルバ|データベース|キャッシュ|SDK|CLI|Lambda|ドライバー?|プラグイン|アプリ|アプリケーション)(?:側)?[はがも][^。、がはたる]{0,20}一時的に覚え/ },
  { word: /(?<![\p{Script=Han}り])組(?:む|ん(?=[でだ])|み(?=ます|まし|ません)|め(?=る|ます|まし|ば))/gu, note: "ポリシーやクエリを作る意味なら「作成する」か「組み立てる」と書く。ほかの意味ならそのままでよい", before: /(?:ポリシー|クエリー?|SQL|URL|ARN|(?:条件|計算|論理)式|正規表現|パス|文字列|JSON|YAML|コマンド|リクエスト|条件|ルール|VCL|設定)(?: ?\([^()]*\))?[)`」\s]*を\s*$/ },
  { word: /(?<![\p{Script=Han}\p{Script=Katakana}ーA-Za-z0-9]|向け|向けの)アプリ(?=のサーバー|層|とデータベース)/gu, note: "サーバーで動くプログラムなら「アプリケーション」と書く。スマートフォンのアプリのような固定の言い方ならそのままでよい", not: /スマホ|スマートフォン|タブレット|モバイル|iOS|Android|端末|パソコン|(?<![A-Za-z])PC(?![A-Za-z])|ストア|インストール|タップ|ホーム画面|アイコン/ },
  { word: /(?<![\p{Script=Han}\p{Script=Katakana}ーA-Za-z0-9]|向け|向けの)アプリ(?=の?(?:コード|ログ(?!イン))|[をが](?:再起動|デプロイ|動か))/gu, note: "サーバーで動くプログラムなら「アプリケーション」と書く。スマートフォンのアプリのような固定の言い方ならそのままでよい", needs: /サーバー|Lambda|ECS|Kubernetes|コンテナ|デプロイ|インスタンス|リポジトリ/, not: /スマホ|スマートフォン|タブレット|モバイル|iOS|Android|端末|パソコン|(?<![A-Za-z])PC(?![A-Za-z])|ストア|インストール|タップ|ホーム画面|アイコン/ },
];
module.exports = (context) => {
  const { Syntax, RuleError, report, getSource, locator } = context;
  const skipped = new Set([Syntax.Link, Syntax.BlockQuote, Syntax.Emphasis, Syntax.Image]);
  const sentenceAt = (doc, index) => {
    const start = Math.max(doc.lastIndexOf("。", index - 1), doc.lastIndexOf("\n", index - 1)) + 1;
    const ends = [doc.indexOf("。", index), doc.indexOf("\n", index)].filter((i) => i >= 0);
    return doc.slice(start, ends.length ? Math.min(...ends) : doc.length);
  };
  const lineBefore = (doc, index) => doc.slice(doc.lastIndexOf("\n", index - 1) + 1, index).replace(/\]\([^)]*\)/g, "");
  return {
    [Syntax.Str](node) {
      for (let p = node.parent; p; p = p.parent) if (skipped.has(p.type)) return;
      const doc = context.getSource();
      for (const { word, note, needs, needsDoc, not, before } of words) {
        for (const match of getSource(node).matchAll(word)) {
          const index = node.range[0] + match.index;
          const sentence = sentenceAt(doc, index);
          if (needs && !needs.test(sentence)) continue;
          if (needsDoc && !needsDoc.test(doc)) continue;
          if (not && not.test(sentence)) continue;
          if (before && !before.test(lineBefore(doc, index))) continue;
          report(node, new RuleError(`「${match[0]}」: ${note}。`, { padding: locator.range([match.index, match.index + match[0].length]) }));
        }
      }
    },
  };
};
