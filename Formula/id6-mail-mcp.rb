class Id6MailMcp < Formula
  desc "Read-only Outlook mail search MCP server for AI agents, via id6"
  homepage "https://github.com/Jeff-Tian/id6-mail-mcp"
  url "https://api.nuget.org/v3-flatcontainer/jefftian.id6mail.mcp/1.1.1/jefftian.id6mail.mcp.1.1.1.nupkg",
      using: :nounzip
  version "1.1.1"
  sha256 "e81c7835adb23f7b40e2a11905fc57e7fe4583131940fe0105f6781442e2a00b"
  license "MIT"

  depends_on "dotnet"

  def install
    system "dotnet", "tool", "install",
           "--tool-path", libexec,
           "--add-source", buildpath,
           "--version", version.to_s,
           "JeffTian.Id6Mail.Mcp"
    bin.install_symlink libexec/"id6-mail-mcp"
  end

  test do
    assert_path_exists bin/"id6-mail-mcp"
  end

  def caveats
    <<~EOS
      This formula ships its own copy of id6-mail-mcp. If you also keep the .NET
      global tool, update it to match:
        dotnet tool update -g JeffTian.Id6Mail.Mcp --version #{version}
      To (re)register the MCP server with your editors:
        id6-mail-mcp setup --command #{opt_bin}/id6-mail-mcp
      If the mail tools return login_required:
        id6-mail-mcp login
    EOS
  end

  post_install_steps do
    # `run` gives the step a closed stdin, so reattach it to the terminal for the prompt.
    run "/bin/sh",
        args: ["-c", "exec #{HOMEBREW_PREFIX}/opt/id6-mail-mcp/bin/id6-mail-mcp setup " \
                     "--command #{HOMEBREW_PREFIX}/opt/id6-mail-mcp/bin/id6-mail-mcp < /dev/tty"],
        must_succeed: false
  end
end
