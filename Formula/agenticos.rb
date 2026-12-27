require "language/node"
require "json"

class Agenticos < Formula
  desc "Unhobbled project physics and two-tier memory micro-kernel"
  homepage "https://github.com/madlouse/AgenticOS"
  url "https://github.com/madlouse/homebrew-agenticos/releases/download/v1.2.2/agenticos-1.2.2.tgz"
  version "1.2.2"
  sha256 "262e42e2bda592f51ab46aa90c03c5ab865dca3e4b27b83d5eca87d1bacf747a"
  license "MIT"

  depends_on "node"

  def install
    empty_cache = buildpath/"agenticos-empty-npm-cache"
    rm_rf empty_cache
    empty_cache.mkpath
    # Prove the bundled dependency closure installs cleanly without Homebrew's shared npm cache.
    begin
      system "npm", "install", *std_npm_args, "--offline", "--cache=#{empty_cache}",
             "--no-audit", "--no-fund"
    ensure
      rm_rf empty_cache
    end
    bin.install_symlink Dir["#{libexec}/bin/*"]
  end

  def post_install
    (var/"agenticos").mkpath
    ohai "AgenticOS v#{version} installed!"
    ohai "Workspace directory ensured at: #{var}/agenticos"
    ohai "Set AGENTICOS_HOME in ~/.zshrc or ~/.bashrc:"
    ohai "  export AGENTICOS_HOME=\"#{var}/agenticos\""
    ohai "Sync MCP & skills across hosts: agenticos sync --home \"#{var}/agenticos\""
    ohai "Check runtime health:          agenticos doctor --home \"#{var}/agenticos\""
  end

  def caveats
    <<~EOS
      AgenticOS #{version} has been installed (reminder-only; no user configs were mutated).

      1. Set AGENTICOS_HOME (add to ~/.zshrc or ~/.bashrc, and launchctl setenv on macOS GUI hosts):
           export AGENTICOS_HOME="#{var}/agenticos"

      2. Sync MCP server entries across Claude Code, Codex CLI, Cursor, Gemini, Hermes Agent,
         and (when ~/.gemini/config/mcp_config.json or ~/.gemini/antigravity exists) Antigravity:
           agenticos sync --home "$AGENTICOS_HOME"
         (Pass --skills-dir <dir> to link skills into the 7 supported skill directories.)

      3. Verify Node >= 22.5.0 node:sqlite, harness configs, and legacy hints:
           agenticos doctor --home "$AGENTICOS_HOME"

      4. Register or upgrade repositories:
           agenticos register /path/to/repo --upgrade-v1
           agenticos init-entry --project <project_id>
           # Or keep a clean repo 0-byte with:
           agenticos register /path/to/repo --local-only
    EOS
  end

  test do
    package_root = libexec/"lib/node_modules/agenticos"
    metadata = JSON.parse((package_root/"package.json").read)
    assert_equal version.to_s, metadata.fetch("version")
    bins = metadata.fetch("bin")
    assert bins.key?("agenticos"), "package CLI inventory omits agenticos"
    assert bins.key?("agenticos-mcp"), "package CLI inventory omits agenticos-mcp"
    bins.each do |name, target|
      installed = bin/name
      assert_predicate installed, :executable?
      assert_equal (package_root/target).realpath, installed.realpath
      assert installed.realpath.to_s.start_with?("#{prefix.realpath}/")
    end
    assert_equal version.to_s, shell_output("#{bin}/agenticos --version").strip
    init_req = JSON.generate({
      jsonrpc: "2.0",
      id: 1,
      method: "initialize",
      params: { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "brew-test", version: "1.0" } },
    }) + "\n"
    mcp_res = JSON.parse(pipe_output("#{bin}/agenticos-mcp", init_req, 0).strip)
    assert_equal version.to_s, mcp_res.dig("result", "serverInfo", "version")
  end
end
