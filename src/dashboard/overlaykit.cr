require "ovr_overlaykit_cr"

# 描く先は、共通のライブラリ ovr_overlaykit_cr が持つ。
#
# Canvas と、libcairo で描く実装がそれにあたる。
# もとはこのディレクトリにあり、KxNotifyUtils と同じ内容を別々に持っていた（KxNotifyUtils の issue #131）。
#
# ここでは、ライブラリの型へ Dashboard の中の名前を付ける。
# 画面（View）と進め方（Usecase）は、これまでと同じ名前で描く先を呼べる。
#
# SteamVR への接続は、まだこのアプリの SteamVR::Repository が持つ。
# タブの作り直しに要る呼び出しがライブラリに入ってから替える。
module Dashboard
  alias Color = OvrOverlaykit::Color
  alias Align = OvrOverlaykit::Align
  alias Canvas = OvrOverlaykit::Canvas
  alias CairoCanvas = OvrOverlaykit::CairoCanvas
end
