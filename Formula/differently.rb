class Differently < Formula
  desc "Self-hosted control plane for sandboxes"
  homepage "https://different-ai.github.io/differently/"
  license "Apache-2.0"

  tag = "v0.1.0-rc.12"

  on_macos do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_arm64.tar.gz"
      sha256 "baed5c0864ae40d6e77aa20eee3638762d9f98a2a44fae8c8ccce14f383dc805"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_amd64.tar.gz"
      sha256 "73540787bc533807d08b5833892fd4c9a7c85d4049d3c3a7617983c86c8b3e28"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_arm64.tar.gz"
      sha256 "f2fa4a0227a140cb128f2ca4ba8aef49d90da66a799e86c9f13b1739394d1c07"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_amd64.tar.gz"
      sha256 "7b291f05a55f8d766a3b354c1845cdb7bfd18a40a3b382a87e363bff5faf98fe"
    end
  end

  def install
    bin.install "differently", "differently-server"
    prefix.install "LICENSE", "NOTICE"
  end

  test do
    assert_match "v#{version}", shell_output("#{bin}/differently --version")
    assert_match "v#{version}", shell_output("#{bin}/differently-server version")
    assert_match "__start_differently", shell_output("#{bin}/differently completion bash")
  end
end
