class GitCwt < Formula
  desc "Find Git worktrees by branch name, commit hash, or fuzzy branch match"
  homepage "https://github.com/Jeff-Tian/homebrew-tools"
  url "https://github.com/Jeff-Tian/homebrew-tools.git", branch: "main", using: :git
  version "0.1.0"
  license "MIT"
  head "https://github.com/Jeff-Tian/homebrew-tools.git", branch: "main"

  depends_on "git"

  def install
    # Copy from the tap checkout so PR CI can test the PR-branch source,
    # and Homebrew never moves the tracked file out of the tap.
    tap_bin = File.expand_path("../bin", __dir__)
    cp "#{tap_bin}/git-cwt", "bin/git-cwt"
    bin.install "bin/git-cwt"
  end

  test do
    assert_match "git-cwt #{version}", shell_output("#{bin}/git-cwt --version")
    assert_match "case-insensitive substring", shell_output("#{bin}/git-cwt --help")
  end
end
