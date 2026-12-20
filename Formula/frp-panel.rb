class FrpPanel < Formula
  desc "Agent and console for FRP-Panel (WireGuard fix build)"
  homepage "https://github.com/lipanre/frp-panel"
  version "wg-fix-454563a"
  license "AGPL-3.0-only"

  on_macos do
    on_arm do
      url "https://github.com/lipanre/frp-panel/releases/download/wg-fix-latest/frp-panel-darwin-arm64"
      sha256 "18e9ef400a513d62ffa7626db43d0b3ac3f92e609eb7bdae5549749df66e7c4e"
    end

    on_intel do
      url "https://github.com/lipanre/frp-panel/releases/download/wg-fix-latest/frp-panel-darwin-amd64"
      sha256 "df5d89a09009c6cc4fd6e12e1027beb27fc0355895272b0fda403ca81e703257"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/lipanre/frp-panel/releases/download/wg-fix-latest/frp-panel-linux-arm64"
      sha256 "324d59237bcea8a216ef31b755121d3ef19625c61ce48198d3757a0a42b12b7e"
    end

    on_intel do
      url "https://github.com/lipanre/frp-panel/releases/download/wg-fix-latest/frp-panel-linux-amd64"
      sha256 "daf40aba8bc6b42376d06308840762b50422a62d37c03bc9601761dcbdb27d52"
    end
  end

  def install
    binary = Dir["frp-panel-*"].first
    odie "Unable to locate the downloaded frp-panel binary" if binary.nil?

    bin.install binary => "frp-panel"
    chmod 0755, bin/"frp-panel"

    (buildpath/"agent.env").write <<~EOS
      # frp-panel agent 配置文件（Homebrew 固定路径）
      # 修改后执行：sudo brew services restart frp-panel
      #
      # 必填（二选一）：
      #   1) 已有节点凭据：
      # AGENT_ID=
      # AGENT_SECRET=
      #   2) 使用控制台生成的 join token，首次启动自动注册：
      # FRPP_TOKEN=
      #
      # Master 地址（按实际填写）：
      # AGENT_API_URL=http://<master-ip>:9881
      # AGENT_RPC_URL=grpc://<master-ip>:9882
      # AGENT_TLS_INSECURE_SKIP_VERIFY=false
      #
      # Agent 身份文件（root 运行时固定放这里，避免写进 /var/root）：
      AGENT_STATE_FILE=#{var}/frp-panel/agent.json
    EOS

    # 用 `etc.install` 写入 $HOMEBREW_PREFIX/etc/frp-panel/agent.env；
    # 已存在的用户配置不会被覆盖（新版默认值会写成 agent.env.default）。
    (etc/"frp-panel").install "agent.env"
    chmod 0600, etc/"frp-panel/agent.env"
  end

  service do
    run [opt_bin/"frp-panel", "agent", "--env-file", etc/"frp-panel/agent.env"]
    require_root true
    keep_alive true
    working_dir var/"frp-panel"
    log_path var/"log/frp-panel.log"
    error_log_path var/"log/frp-panel.err.log"
    environment_variables PATH: std_service_path_env
  end

  def caveats
    <<~EOS
      frp-panel agent 的配置文件固定在：
        #{etc}/frp-panel/agent.env

      编辑该文件（至少填写 AGENT_ID 与 AGENT_SECRET，或 FRPP_TOKEN 及 Master 地址）
      后，以 root 启动服务：

        sudo brew services start frp-panel

      日志：
        #{var}/log/frp-panel.log
        #{var}/log/frp-panel.err.log

      服务 label：sh.brew.frp-panel
    EOS
  end

  test do
    assert_match "frp-panel", shell_output("#{bin}/frp-panel --help")
    assert_match "wg-fix", shell_output("#{bin}/frp-panel version 2>&1")
  end
end
