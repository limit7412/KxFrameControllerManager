require "../spec_helper"
require "file_utils"
require "../../src/oyasumivr/repository"

# helper の置き場所と /proc を、一時ディレクトリの中に作る。
private def with_layout(& : String, String ->) : Nil
  base = File.join(Dir.tempdir, "kxfcm-oyasumivr-#{Random.rand(1_000_000)}")
  root = File.join(base, "oyasumivr_helper")
  proc_directory = File.join(base, "proc")
  FileUtils.mkdir_p(root)
  FileUtils.mkdir_p(proc_directory)
  begin
    yield root, proc_directory
  ensure
    FileUtils.rm_rf(base)
  end
end

private def install(root : String, release : String) : String
  directory = File.join(root, "releases", release)
  FileUtils.mkdir_p(directory)
  binary = File.join(directory, "oyasumivr-frame-helper")
  File.write(binary, "")
  current = File.join(root, "current")
  File.delete?(current)
  File.symlink("releases/#{release}", current)
  binary
end

private def run(proc_directory : String, pid : Int32, executable : String) : Nil
  FileUtils.mkdir_p(File.join(proc_directory, pid.to_s))
  File.symlink(executable, File.join(proc_directory, pid.to_s, "exe"))
end

describe OyasumiVR::FileHelperRepository do
  it "置き場所が無ければ、入っていないと答える" do
    with_layout do |root, proc_directory|
      status = OyasumiVR::FileHelperRepository.new(File.join(root, "missing"), proc_directory).inspect_helper
      status.state.should eq OyasumiVR::HelperState::NotInstalled
      status.version.should be_nil
    end
  end

  it "入っていてプロセスが無ければ、止まっていると答え、current のリンク先から版を読む" do
    with_layout do |root, proc_directory|
      install(root, "26.11.3")
      run(proc_directory, 100, "/usr/bin/bash")
      status = OyasumiVR::FileHelperRepository.new(root, proc_directory).inspect_helper
      status.state.should eq OyasumiVR::HelperState::Stopped
      status.version.should eq "26.11.3"
    end
  end

  it "helper の実行ファイルで動くプロセスがあれば、動いていると答える" do
    with_layout do |root, proc_directory|
      binary = install(root, "26.11.3")
      run(proc_directory, 100, "/usr/bin/bash")
      run(proc_directory, 2345, binary)
      status = OyasumiVR::FileHelperRepository.new(root, proc_directory).inspect_helper
      status.state.should eq OyasumiVR::HelperState::Running
      status.version.should eq "26.11.3"
    end
  end

  it "入れ替えで消された実行ファイルで動いているプロセスも、動いていると数える" do
    with_layout do |root, proc_directory|
      install(root, "26.12.0")
      run(proc_directory, 2345, "/home/steamos/.local/share/oyasumivr_helper/releases/26.11.3/oyasumivr-frame-helper (deleted)")
      status = OyasumiVR::FileHelperRepository.new(root, proc_directory).inspect_helper
      status.state.should eq OyasumiVR::HelperState::Running
      status.version.should eq "26.12.0"
    end
  end

  it "巻き戻しで current が置き換える前の版を指していても、版を読める" do
    with_layout do |root, proc_directory|
      install(root, "26.11.3.replaced")
      OyasumiVR::FileHelperRepository.new(root, proc_directory).inspect_helper.version.should eq "26.11.3"
    end
  end

  it "プロセスの番号でない /proc の項目と、exe を読めないプロセスは飛ばす" do
    with_layout do |root, proc_directory|
      install(root, "26.11.3")
      FileUtils.mkdir_p(File.join(proc_directory, "self"))
      FileUtils.mkdir_p(File.join(proc_directory, "1"))
      status = OyasumiVR::FileHelperRepository.new(root, proc_directory).inspect_helper
      status.state.should eq OyasumiVR::HelperState::Stopped
    end
  end

  it "current がリンクでなければ、版は分からないまま状態だけを答える" do
    with_layout do |root, proc_directory|
      FileUtils.mkdir_p(File.join(root, "current"))
      File.write(File.join(root, "current", "oyasumivr-frame-helper"), "")
      status = OyasumiVR::FileHelperRepository.new(root, proc_directory).inspect_helper
      status.state.should eq OyasumiVR::HelperState::Stopped
      status.version.should be_nil
    end
  end
end

describe OyasumiVR::ProcSteamLinkRepository do
  it "vrlink のプロセスがあれば、PC につないでいると答える" do
    with_layout do |_root, proc_directory|
      run(proc_directory, 100, "/usr/bin/bash")
      run(proc_directory, 9078, "/opt/steamvr/tools/vrlink/bin/linuxarm64/vrlink")
      OyasumiVR::ProcSteamLinkRepository.new(proc_directory).streaming?.should be_true
    end
  end

  it "vrlink のプロセスが無ければ、つないでいないと答える。名前が似ているだけのプロセスは数えない" do
    with_layout do |_root, proc_directory|
      run(proc_directory, 100, "/opt/steamvr/bin/linuxarm64/vrserver")
      run(proc_directory, 101, "/opt/steamvr/bin/linuxarm64/vrlink-helper")
      run(proc_directory, 102, "/home/steamos/.local/share/oyasumivr_helper/current/oyasumivr-frame-helper")
      OyasumiVR::ProcSteamLinkRepository.new(proc_directory).streaming?.should be_false
    end
  end

  it "/proc が読めなければ、つないでいないと答える" do
    with_layout do |_root, proc_directory|
      OyasumiVR::ProcSteamLinkRepository.new(File.join(proc_directory, "missing")).streaming?.should be_false
    end
  end
end
