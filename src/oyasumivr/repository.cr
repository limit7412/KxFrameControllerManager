require "./models"

module OyasumiVR
  # helper の状態を調べる外部境界。
  abstract class HelperRepository
    abstract def inspect_helper : HelperStatus
  end

  # ヘッドセットのファイルとプロセスの一覧から helper の状態を調べる。
  #
  # helper は OyasumiVR が SSH で入れる。置き場所は ~/.local/share/oyasumivr_helper/ で、
  # current が releases/<版> を指すシンボリックリンクになっている（OyasumiVR の helper.sh）。
  # helper の WSS（38440）には尋ねない。あの口は PC ごとのトークンで守られており、第三者には開いていない。
  class FileHelperRepository < HelperRepository
    BINARY = "oyasumivr-frame-helper"
    # 修復で入れ直したとき、置き換える前の版は releases/<版>.replaced として残る。
    # 巻き戻しで current がそこを指していても、版は同じである。
    REPLACED_SUFFIX = ".replaced"
    # 動いている実行ファイルが消されると、/proc の exe のリンク先にこの印が付く。
    # helper の入れ替えの直後は、古い実行ファイルで動いているプロセスがこれにあたる。
    DELETED_SUFFIX = " (deleted)"

    def initialize(@root : String, @proc_directory : String = "/proc")
    end

    def inspect_helper : HelperStatus
      return HelperStatus.new(HelperState::Running, version) if running?
      return HelperStatus.new(HelperState::Stopped, version) if installed?
      HelperStatus.new(HelperState::NotInstalled)
    end

    private def current : String
      File.join(@root, "current")
    end

    private def installed? : Bool
      File.exists?(File.join(current, BINARY))
    end

    # current のリンク先の名前が版である。リンクでなければ版は分からない。
    private def version : String?
      target = File.readlink(current)
      name = File.basename(target).rchop(REPLACED_SUFFIX)
      name.empty? ? nil : name
    rescue File::Error
      nil
    end

    # 実行ファイルの名前が helper のものであるプロセスを探す。
    #
    # comm は 15 字で切れるため使わない。ほかの利用者のプロセスの exe は読めないが、
    # helper は本ツールと同じ利用者の systemd のユニットで動くので、読めるものだけを見れば足りる。
    private def running? : Bool
      Dir.each_child(@proc_directory) do |entry|
        next unless entry.each_char.all?(&.ascii_number?)
        target = File.readlink(File.join(@proc_directory, entry, "exe")) rescue next
        return true if File.basename(target.rchop(DELETED_SUFFIX)) == BINARY
      end
      false
    rescue File::Error
      false
    end
  end
end
