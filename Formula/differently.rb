class Differently < Formula
  desc "Self-hosted control plane for sandboxes"
  homepage "https://different-ai.github.io/differently/"
  license "Apache-2.0"

  tag = "v0.1.0-rc.9"

  on_macos do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_arm64.tar.gz"
      sha256 "c54da14bcaa74a4d05a0f99a65b830afa396438936b05600fe76b1ee25ce10de"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_amd64.tar.gz"
      sha256 "cfb8afa5539e96d467668fb78089d618e4d67779fa4ee3776921f0481fc1494a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_arm64.tar.gz"
      sha256 "d3beef6aecaecdb1ebadec821227cd7a7918d367404d474c72f442d6e80f1306"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_amd64.tar.gz"
      sha256 "2bdef42c007895343c5c65970f8fb2385dc60491c5ae0ec568275ae0bebe9aa8"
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
