require "../config/models"
require "./models"
require "./repository"

module OyasumiVR
  # helper の状態を持ち、明るさを OyasumiVR に任せるかを答える。
  #
  # 調べた結果は REFRESH の間だけ使い回す。設定画面は 1 秒ごとに状態を読み直すが、
  # helper の状態は入れ直しや停止でしか変わらず、そのたびに /proc を走査するほどの鮮度は要らない。
  class Usecase
    REFRESH = 5.seconds

    def initialize(@repository : HelperRepository, @config : Config::OyasumiVRSection = Config::OyasumiVRSection.new)
      @status = nil.as(HelperStatus?)
      @inspected_at = nil.as(Time::Instant?)
    end

    def apply(@config : Config::OyasumiVRSection) : Nil
    end

    def status(now : Time::Instant = Time.instant) : HelperStatus
      status = @status
      inspected_at = @inspected_at
      return status if status && inspected_at && now - inspected_at < REFRESH

      @inspected_at = now
      @status = @repository.inspect_helper
    end

    # 明るさを OyasumiVR に任せるか。
    #
    # 任せるのは helper が動いている間だけにする。止まっていれば OyasumiVR は明るさを変えられず、
    # 任せると誰も明るさを下げなくなる。
    # helper は PC とつながっていなくても動き続けるため、動いていても OyasumiVR が今使われているとは限らない。
    # その区別は付けられないので、任せるかは利用者が設定で選ぶ。
    def delegating?(now : Time::Instant = Time.instant) : Bool
      @config.delegate && status(now).state.running?
    end
  end
end
