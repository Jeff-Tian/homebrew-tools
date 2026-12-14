class GitDwt < Formula
  desc "Safely remove Git worktrees by branch name or commit hash"
  homepage "https://github.com/Jeff-Tian/homebrew-tools"
  url "https://github.com/Jeff-Tian/homebrew-tools.git",
      branch:   "main",
      revision: "8d9658ec185befbba7bb7749e7011f86daa5e1bf",
      using:    :git
  version "0.1.0"
  license "MIT"
  head "https://github.com/Jeff-Tian/homebrew-tools.git", branch: "main"

  depends_on "git"

  def install
    tap_bin = File.expand_path("../bin", __dir__)
    cp "#{tap_bin}/git-dwt", "bin/git-dwt"
    bin.install "bin/git-dwt"
  end

  test do
    assert_match "git-dwt #{version}", shell_output("#{bin}/git-dwt --version")
    output = shell_output("#{bin}/git-dwt --help")
    assert_match "Usage:", output
    assert_match "worktree", output

    system "git", "init", "-q", "sample"
    cd "sample" do
      system "git", "config", "user.email", "test@example.com"
      system "git", "config", "user.name", "Tester"
      File.write("file", "base")
      system "git", "add", "file"
      system "git", "commit", "-qm", "base"
      system "git", "branch", "feature/remove-me"
      system "git", "worktree", "add", "-q", testpath/"remove-me", "feature/remove-me"
      system bin/"git-dwt", "feature/remove-me"
      refute_predicate testpath/"remove-me", :exist?
    end
  end
end
