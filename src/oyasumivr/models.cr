# OyasumiVR との連携。
#
# OyasumiVR は PC で動き、ヘッドセットへ入れた helper（oyasumivr-frame-helper）を通して
# 画面の明るさ（steamvr/analogGain）を変える。本ツールの省電力も同じキーを書き換える。
# ここでは helper が入っているか、動いているか、ヘッドセットが Steam Link で PC の画面を映しているかを調べ、
# 明るさを OyasumiVR に任せるかを決める。
module OyasumiVR
  # helper の状態。
  enum HelperState
    # 入っていない。
    NotInstalled
    # 入っているが、プロセスが動いていない。
    Stopped
    # プロセスが動いている。
    Running
  end

  # helper を調べた結果。version は入っている版で、読めなければ nil になる。
  record HelperStatus, state : HelperState, version : String? = nil
end
