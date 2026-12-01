class Differently < Formula
  desc "Self-hosted control plane for sandboxes"
  homepage "https://different-ai.github.io/differently/"
  version "0.1.0-rc.1"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/v#{version}/differently_v#{version}_darwin_arm64.tar.gz"
      sha256 "30cc77899b8b6aa942b0b8034d22cb7e1db00c0703e92b32f29cf562990585e2"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/v#{version}/differently_v#{version}_darwin_amd64.tar.gz"
      sha256 "89f8eeb0d9756f50c64a2107813b58ded843a585b44e732cadb9342e9d7500b4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/v#{version}/differently_v#{version}_linux_arm64.tar.gz"
      sha256 "ccb30d88dd4b7696f2e53053a212a2848aabd3217833545f04bed79952156562"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/v#{version}/differently_v#{version}_linux_amd64.tar.gz"
      sha256 "07c08edd4cb2720e9328452dd1ec099a33fe0d59f72166fa4799675e5568482f"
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
