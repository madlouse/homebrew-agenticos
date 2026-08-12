require "language/node"
require "json"
require "digest"

class Agenticos < Formula
  desc "AI-native project management MCP server for coding agents"
  homepage "https://github.com/madlouse/AgenticOS"
  url "https://github.com/madlouse/homebrew-agenticos/releases/download/v0.6.5/agenticos-mcp-0.6.5.tgz"
  version "0.6.5"
  sha256 "fc2ce20d8c61f7896e2c31ecde8eda3d3b3823adcd5cc4f256bf30fe2dfb5943"
  license "MIT"

  depends_on "node"

  def install
    empty_cache = buildpath/"agenticos-empty-npm-cache"
    rm_rf empty_cache
    empty_cache.mkpath
    # The release contract requires proving the bundled closure without Homebrew's shared npm cache.
    begin
      system "npm", "install", *std_npm_args, "--offline", "--cache=#{empty_cache}",
             "--no-audit", "--no-fund"
    ensure
      rm_rf empty_cache
    end
    bin.install_symlink Dir["#{libexec}/bin/*"]
  end

  def post_install
    system "node", libexec/"lib/node_modules/agenticos-mcp/bin/seal-operator-presence.mjs"
    (var/"agenticos").mkpath
    ohai "AgenticOS installed!"
    ohai "Workspace directory created at: #{var}/agenticos"
    ohai ""
    ohai "Add the following to your shell profile (~/.zshrc or ~/.bashrc):"
    ohai "  export AGENTICOS_HOME=\"#{var}/agenticos\""
    ohai ""
    ohai "Then run: agenticos-bootstrap --workspace \"#{var}/agenticos\" --first-run --auto-configure-hooks"
    ohai "First-run mode installs AgenticOS activation Skills for Codex, Claude Code, " \
         "Cursor, Gemini CLI, and Hermes Agent when selected."
    ohai "On macOS, first-run mode also enables launchctl persistence for GUI/session inheritance."
    ohai "To audit the current Homebrew/runtime bootstrap state without changes, use: agenticos-config --validate"
    ohai "Then run: agenticos-bootstrap --workspace \"#{var}/agenticos\" --all " \
         "--install-skills --auto-configure-hooks --verify"
    ohai "Or bootstrap your agent manually (see caveats below) and restart the tool."
  end

  def caveats
    <<~EOS
      AgenticOS has been installed.

      Homebrew installs the binary only. It does not create or select a workspace, edit AI tool
      configs, restart the tool, or prove activation automatically.

      1. Set AGENTICOS_HOME to the workspace created by Homebrew (add to ~/.zshrc or ~/.bashrc):
           export AGENTICOS_HOME="#{var}/agenticos"

         The workspace directory has already been created at #{var}/agenticos.
         Keep it separate from any source checkout — binary and workspace are independent.

      2. Bootstrap one officially supported agent:

         Recommended helper
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --first-run --auto-configure-hooks

           First-run mode registers MCP, persists AGENTICOS_HOME where applicable,
           and installs the AgenticOS activation Skill for Codex, Claude Code, Cursor, Gemini CLI, and Hermes Agent when
           those agents are selected. The Skill helps natural-language requests
           such as "switch to 360Teams" or "切换到 360Teams 项目" discover and
           call AgenticOS MCP before filesystem guessing.

         macOS GUI/session helper
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --persist-shell-env --persist-launchctl-env --apply

         Claude Code PWD guidance hook
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --agent claude-code --auto-configure-hooks --apply

           The hook reads Claude Code PostToolUse stdin and feeds the switched
           project path back into Claude. It cannot mutate a parent shell PWD.

         Activation Skill install/update
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --agent codex --install-skills --apply
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --agent claude-code --install-skills --apply
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --agent cursor --install-skills --apply
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --agent gemini-cli --install-skills --apply
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --agent hermes-agent --install-skills --apply

           AgenticOS-managed Skill files are updated by content hash. User-modified
           files are not overwritten unless you rerun with --force-skills.

         Claude Code
           claude mcp add agenticos -s user -e AGENTICOS_HOME="$AGENTICOS_HOME" -- agenticos-mcp

         Codex
           codex mcp add --env AGENTICOS_HOME="$AGENTICOS_HOME" agenticos -- agenticos-mcp

         Cursor (~/.cursor/mcp.json)
           {
             "mcpServers": {
               "agenticos": {
                 "command": "agenticos-mcp",
                 "args": [],
                 "env": {
                   "AGENTICOS_HOME": "/absolute/path/to/your/AgenticOS-workspace"
                 }
                }
              }
            }

         Gemini CLI
           gemini mcp add -s user -e AGENTICOS_HOME="$AGENTICOS_HOME" agenticos agenticos-mcp

      3. Restart the AI tool.

      4. Verify the Homebrew/runtime bootstrap state:
           agenticos-config --validate
           agenticos-bootstrap --workspace "$AGENTICOS_HOME" --all --install-skills --auto-configure-hooks --verify

         Then confirm the server is listed in the tool's MCP diagnostics and explicitly call
         agenticos_list.

      5. If Claude Code or Codex still points at a source checkout path, remove the stale entry
         and re-add the canonical binary entrypoint:

         Claude Code
           claude mcp get agenticos
           claude mcp remove agenticos -s user
           claude mcp add agenticos -s user -e AGENTICOS_HOME="$AGENTICOS_HOME" -- agenticos-mcp

         Codex
           codex mcp list
           codex mcp get agenticos
           codex mcp remove agenticos
           codex mcp add --env AGENTICOS_HOME="$AGENTICOS_HOME" agenticos -- agenticos-mcp

      6. Product policy: Homebrew installation itself is reminder-only.
         It does not mutate user agent configs by default. The shipped
         agenticos-bootstrap command performs only the explicit --apply/--first-run
         operations requested by the user; silent config mutation is out of scope.
    EOS
  end

  test do
    package_root = libexec/"lib/node_modules/agenticos-mcp"
    metadata = JSON.parse((package_root/"package.json").read)
    bins = metadata.fetch("bin")
    assert bins.key?("agenticos-mcp"), "package CLI inventory omits agenticos-mcp"
    bins.each do |name, target|
      installed = bin/name
      assert_predicate installed, :executable?
      assert_equal (package_root/target).realpath, installed.realpath
      assert installed.realpath.to_s.start_with?("#{prefix.realpath}/")
    end
    assert_match version.to_s, shell_output("#{bin}/agenticos-mcp --version")
    wrapper = (package_root/"bin/agenticos-operator-presence").read
    expected = wrapper.match(/^TRANSITION_CLI_SHA256='([0-9a-f]{64})'$/)&.captures&.first
    actual = Digest::SHA256.file(package_root/"build/verification-transition.js").hexdigest
    assert_equal actual, expected, "operator-presence wrapper must bind the Homebrew-transformed CLI"
  end
end
