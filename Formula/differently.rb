class Differently < Formula
  desc "Self-hosted control plane for sandboxes"
  homepage "https://different-ai.github.io/differently/"
  license "Apache-2.0"

  tag = "v0.1.0-rc.10"

  on_macos do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_arm64.tar.gz"
      sha256 "ccda9ea5a6e3abd0e72204e011ec40d971696f9e081a20fed2cf9016a05ad5d2"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_amd64.tar.gz"
      sha256 "9b421aebd8e838205b0d736bf9c1cbf8ec47ece05a779db12f83f80d25c2b70c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_arm64.tar.gz"
      sha256 "83d6c8edd81cc873025900d1973531d9de636903050249622d61021150c47a1e"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_amd64.tar.gz"
      sha256 "0ab262cbc46bfd85bdc0ca1dd842987f7e3c116c3d55459c46fe576f8e12525f"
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
