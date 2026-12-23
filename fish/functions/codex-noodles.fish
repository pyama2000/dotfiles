# GitHub Noodles (noodles-remote MCP) は GITHUB_PAT から Bearer トークンを読むので、
# gh のトークンをこの起動だけに渡して Codex を立ち上げる。
function codex-noodles
    set -l token (env -u GH_TOKEN -u GITHUB_TOKEN -u GH_DEBUG -u DEBUG gh auth token --hostname github.com 2>/dev/null)
    if test -z "$token"
        echo 'No GitHub CLI token retrieved; Codex was not started.' >&2
        return 1
    end
    GITHUB_PAT=$token codex --no-daemon $argv
end
