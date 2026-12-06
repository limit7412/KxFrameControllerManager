require "../spec_helper"
require "../../src/oyasumivr/usecase"

private class FakeHelper < OyasumiVR::HelperRepository
  property status : OyasumiVR::HelperStatus = OyasumiVR::HelperStatus.new(OyasumiVR::HelperState::NotInstalled)
  getter calls : Int32 = 0

  def inspect_helper : OyasumiVR::HelperStatus
    @calls += 1
    @status
  end
end

private class FakeSteamLink < OyasumiVR::SteamLinkRepository
  property? streaming : Bool = true
  getter calls : Int32 = 0

  def streaming? : Bool
    @calls += 1
    @streaming
  end
end

private def build(state : OyasumiVR::HelperState, delegate : Bool, streaming : Bool = true)
  helper = FakeHelper.new
  helper.status = OyasumiVR::HelperStatus.new(state, "26.11.3")
  steam_link = FakeSteamLink.new
  steam_link.streaming = streaming
  config = Config::OyasumiVRSection.new
  config.delegate = delegate
  {OyasumiVR::Usecase.new(helper, steam_link, config), helper, steam_link}
end

describe OyasumiVR::Usecase do
  it "設定が有効で helper が動いているときだけ、明るさを任せる" do
    build(OyasumiVR::HelperState::Running, true)[0].delegating?.should be_true
    build(OyasumiVR::HelperState::Running, false)[0].delegating?.should be_false
    build(OyasumiVR::HelperState::Stopped, true)[0].delegating?.should be_false
    build(OyasumiVR::HelperState::NotInstalled, true)[0].delegating?.should be_false
  end

  it "Steam Link で PC につないでいなければ、helper が動いていても任せない" do
    usecase, _, _ = build(OyasumiVR::HelperState::Running, true, streaming: false)
    usecase.streaming?.should be_false
    usecase.delegating?.should be_false
  end

  it "Steam Link の状態も 5 秒のあいだ使い回し、過ぎたら調べ直す" do
    usecase, _, steam_link = build(OyasumiVR::HelperState::Running, true)
    base = Time.instant
    usecase.delegating?(base).should be_true
    steam_link.streaming = false

    usecase.delegating?(base + 4.seconds).should be_true
    usecase.streaming?(base + 4.seconds).should be_true
    steam_link.calls.should eq 1

    usecase.delegating?(base + 5.seconds).should be_false
    steam_link.calls.should eq 2
  end

  it "調べた結果は 5 秒のあいだ使い回し、過ぎたら調べ直す" do
    usecase, helper, _ = build(OyasumiVR::HelperState::Running, true)
    base = Time.instant
    usecase.status(base).state.running?.should be_true
    helper.status = OyasumiVR::HelperStatus.new(OyasumiVR::HelperState::Stopped, "26.11.3")

    usecase.delegating?(base + 4.seconds).should be_true
    helper.calls.should eq 1

    usecase.delegating?(base + 5.seconds).should be_false
    helper.calls.should eq 2
  end

  it "設定を変えたら、調べ直さなくても答えが変わる" do
    usecase, helper, _ = build(OyasumiVR::HelperState::Running, false)
    base = Time.instant
    usecase.delegating?(base).should be_false

    config = Config::OyasumiVRSection.new
    config.delegate = true
    usecase.apply(config)
    usecase.delegating?(base + 1.second).should be_true
    helper.calls.should eq 1
  end
end
