class Differently < Formula
  desc "Self-hosted control plane for sandboxes"
  homepage "https://different-ai.github.io/differently/"
  license "Apache-2.0"

  tag = "v0.1.0-rc.11"

  on_macos do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_arm64.tar.gz"
      sha256 "06b67e6c409207b854a78a5057fc29f61b431ece3db626c12e5b5beee71c8686"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_darwin_amd64.tar.gz"
      sha256 "5ec21c732626acc21563f19c9d8df6a777ebe27d4232af261b473b104e2ffaca"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_arm64.tar.gz"
      sha256 "9bb184b08cc78f51607a5e5d2e20fc87e63bae893dcc8a0918c1464bc7d427d8"
    end
    on_intel do
      url "https://github.com/different-ai/differently/releases/download/#{tag}/differently_#{tag}_linux_amd64.tar.gz"
      sha256 "f4e2998ba7a9bace3c514c9d9e8979699ea380da01be97a0a18586562e7e20c8"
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
