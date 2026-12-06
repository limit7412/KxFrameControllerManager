require "../config/models"
require "./models"
require "./repository"

module OyasumiVR
  # helper の状態と Steam Link の状態を持ち、明るさを OyasumiVR に任せるかを答える。
  #
  # 調べた結果は REFRESH の間だけ使い回す。設定画面は 1 秒ごとに状態を読み直すが、
  # どちらの状態も利用者の操作でしか変わらず、そのたびに /proc を走査するほどの鮮度は要らない。
  class Usecase
    REFRESH = 5.seconds

    def initialize(@repository : HelperRepository, @steam_link : SteamLinkRepository,
                   @config : Config::OyasumiVRSection = Config::OyasumiVRSection.new)
      @status = nil.as(HelperStatus?)
      @streaming = false
      @inspected_at = nil.as(Time::Instant?)
    end

    def apply(@config : Config::OyasumiVRSection) : Nil
    end

    def status(now : Time::Instant = Time.instant) : HelperStatus
      refresh(now)
    end

    # ヘッドセットが Steam Link で PC の画面を映しているか。
    def streaming?(now : Time::Instant = Time.instant) : Bool
      refresh(now)
      @streaming
    end

    # 明るさを OyasumiVR に任せるか。
    #
    # 任せるのは、helper が動いていて、Steam Link で PC の画面を映している間だけにする。
    # helper が止まっていれば OyasumiVR は明るさを変えられない。
    # helper は PC とつながっていなくても動き続け、PC で OyasumiVR が起動していれば helper との接続も張られるが、
    # OyasumiVR が明るさを変えるのは PC の SteamVR をヘッドセットで見ている間である。
    # それ以外で任せると、誰も明るさを下げなくなる。
    def delegating?(now : Time::Instant = Time.instant) : Bool
      @config.delegate && status(now).state.running? && @streaming
    end

    # helper と Steam Link を同じ時点で調べ直す。
    private def refresh(now : Time::Instant) : HelperStatus
      status = @status
      inspected_at = @inspected_at
      return status if status && inspected_at && now - inspected_at < REFRESH

      @inspected_at = now
      @streaming = @steam_link.streaming?
      @status = @repository.inspect_helper
    end
  end
end
